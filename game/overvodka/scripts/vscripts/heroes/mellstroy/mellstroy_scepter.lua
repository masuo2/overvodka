LinkLuaModifier( "modifier_mellstroy_scepter", "heroes/mellstroy/mellstroy_scepter", LUA_MODIFIER_MOTION_NONE )

mellstroy_scepter = class({})

function mellstroy_scepter:Precache( context )
    PrecacheResource("particle", "particles/heroes/mellstroy/mellstroy_scepter_buff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_1.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_2.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_3.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_4.vpcf", context)
    PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_5.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/mellstroy_sounds.vsndevts", context)
end

function mellstroy_scepter:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        return "mellstroy_scepter_arcana"
    end
    return "mellstroy_scepter"
end

function mellstroy_scepter:GetGoldCost(iLevel)
    local base = self:GetSpecialValueFor("gold_cost")
    local caster = self:GetCaster()
    local low = (caster and not caster:IsNull()) and (tonumber(caster._low_gold) or 0) or 0
    if low == 1 then
        return math.floor(base * 0.75 + 0.5)
    end

    return base
end

function mellstroy_scepter:OnSpellStart()
	if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    caster:AddNewModifier( caster, self, "modifier_mellstroy_scepter", {duration = self:GetSpecialValueFor("duration")} )
    if not caster:HasModifier("modifier_mell_amam") then
        EmitSoundOn("mellstroy_scepter", caster)
    end
end


modifier_mellstroy_scepter = class({})

function modifier_mellstroy_scepter:IsHidden() return false end
function modifier_mellstroy_scepter:IsPurgable() return true end

function modifier_mellstroy_scepter:OnCreated(kv)
    self.k = 0
    self.parent = self:GetParent()
    local ability = self:GetAbility()
    self.purge_threshold = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("damage_cleanse") or 400
    self.reset_interval = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("damage_reset_interval") or 0.5
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() then
        self:Destroy()
        return
    end
    self.damage = 0
    self.on_cooldown = false
    local particle = ParticleManager:CreateParticle("particles/heroes/mellstroy/mellstroy_scepter_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, self.parent)
    self:AddParticle(particle, false, false, -1, false, false)
end

function modifier_mellstroy_scepter:OnRefresh(kv)
    self.parent = self:GetParent()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.purge_threshold = ability:GetSpecialValueFor("damage_cleanse")
        self.reset_interval = ability:GetSpecialValueFor("damage_reset_interval")
    end
    if not IsServer() then return end
    self.damage = 0
    self.on_cooldown = false
    self:StartIntervalThink(-1)
end

function modifier_mellstroy_scepter:OnDestroy()
    if not IsServer() then return end
end

function modifier_mellstroy_scepter:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_TAKEDAMAGE,
    }
end

function modifier_mellstroy_scepter:OnTakeDamage(params)
    if not IsServer() then return end
    if not params or not params.unit or params.unit:IsNull() then return end
    if not self.parent or self.parent:IsNull() then return end
    if params.unit ~= self.parent then return end
    if params.unit:IsIllusion() then return end
    if not params.attacker or params.attacker:IsNull() or not params.attacker:GetPlayerOwner() then return end
    if self.on_cooldown then return end
    local dmg = params.original_damage or 0
    if dmg <= 0 then return end
    self.damage = (self.damage or 0) + dmg
    if self.damage >= (self.purge_threshold or 400) then
        self.damage = 0
        self.on_cooldown = true
        self:FireMeteors()
        self:StartIntervalThink(math.max(0.03, self.reset_interval or 0.5))
    end
end

function modifier_mellstroy_scepter:FireMeteors()
    if not IsServer() then return end
	local caster = self:GetParent()
	if not caster or caster:IsNull() then return end
    local meteors_ability = caster:FindAbilityByName("mellstroy_meteors")
    if not meteors_ability or meteors_ability:IsNull() then return end
    if meteors_ability:GetLevel() < 1 then return end
    self.k = (self.k or 0) % 5 + 1
    local eff = "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_" .. self.k .. ".vpcf"
    EmitSoundOn("mellstroy_scepter_"..self.k, caster)
    local forward_dir = caster:GetForwardVector()
    forward_dir.z = 0
    if forward_dir:Length2D() < 0.001 then
        forward_dir = Vector(1, 0, 0)
    else
        forward_dir = forward_dir:Normalized()
    end
    local angle_step = math.rad(45)
    meteors_ability.tartar = {}
    for i = 0, 7 do
        local angle = angle_step * i
        local cosA  = math.cos(angle)
        local sinA  = math.sin(angle)
        local vx = forward_dir.x * cosA - forward_dir.y * sinA
        local vy = forward_dir.x * sinA + forward_dir.y * cosA
        local dir2d = Vector(vx, vy, 0)
        local proj = {
            Ability             = meteors_ability,
            EffectName          = eff,
            vSpawnOrigin        = caster:GetAbsOrigin(),
            fDistance           = 800,
            fStartRadius        = 115,
            fEndRadius          = 120,
            Source              = caster,
            bHasFrontalCone     = false,
            bReplaceExisting    = false,
            iUnitTargetTeam     = DOTA_UNIT_TARGET_TEAM_ENEMY,
            iUnitTargetType     = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
            bDeleteOnHit        = true,
            vVelocity           = dir2d * 1500,
            bProvidesVision     = true,
            iVisionRadius       = 200,
            iVisionTeamNumber   = caster:GetTeamNumber(),
        }
        ProjectileManager:CreateLinearProjectile(proj)
    end
end

function modifier_mellstroy_scepter:OnIntervalThink()
    if not IsServer() then return end
    self.on_cooldown = false
    self.damage = 0
    self:StartIntervalThink(-1)
end
