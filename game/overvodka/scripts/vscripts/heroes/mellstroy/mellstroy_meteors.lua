LinkLuaModifier("modifier_mellstroy_meteors", "heroes/mellstroy/mellstroy_meteors", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_mellstroy_meteor_slowed_debuff", "heroes/mellstroy/mellstroy_meteors", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_mellstroy_meteor_fired_debuff", "heroes/mellstroy/mellstroy_meteors", LUA_MODIFIER_MOTION_NONE)

mellstroy_meteors = class({})

function mellstroy_meteors:Precache(context)
	PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_1.vpcf", context)
	PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_2.vpcf", context)
	PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_3.vpcf", context)
	PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_4.vpcf", context)
	PrecacheResource("particle", "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_5.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_invoker/invoker_chaos_meteor_burn_debuff.vpcf", context)
	PrecacheResource("soundfile", "soundevents/heroes/mellstroy_sounds.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_warlock.vsndevts", context)
end

function mellstroy_meteors:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster.HasMellstroyArcanaSkin and caster:HasMellstroyArcanaSkin() then
        return "fruits_arcana"
    end
    return "fruits"
end

function mellstroy_meteors:GetGoldCost(iLevel)
    local base = self:GetSpecialValueFor("gold_cost")
    local caster = self:GetCaster()
    local low = (caster and not caster:IsNull()) and (tonumber(caster._low_gold) or 0) or 0
    if low == 1 then
        return math.floor(base * 0.75 + 0.5)
    end

    return base
end

function mellstroy_meteors:OnSpellStart()
    if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
    self.tartar = {}
	EmitSoundOn("fruits", caster)
	caster:AddNewModifier(caster, self, "modifier_mellstroy_meteors", {duration = 7})
end

function mellstroy_meteors:OnProjectileHit( target, location )
    if not IsServer() then return end
    if not target or target:IsNull() or not target:IsAlive() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local stun_time = self:GetSpecialValueFor("meteor_stun")
    local damage = self:GetSpecialValueFor("damage")
    local gold = self:GetSpecialValueFor("gold")
	local fire_duration = self:GetSpecialValueFor("fire_duration")
    self.tartar = self.tartar or {}
    for _,v in ipairs(self.tartar) do
        if v == target then return end
    end
    target:EmitSound("Hero_WarlockGolem.Attack")
    if gold > 0 and target:IsRealHero() and not target:IsIllusion() then
        caster:ModifyGold(gold, false, 0)
        local player = caster:GetPlayerOwner()
        if player and not player:IsNull() then
            SendOverheadEventMessage(player, OVERHEAD_ALERT_GOLD, caster, gold, nil)
        end
    end
    table.insert(self.tartar, target)
    local damageTable = {victim = target, attacker = caster, damage = damage, damage_type = self:GetAbilityDamageType(), ability = self}
    ApplyDamage(damageTable)
    if target and not target:IsNull() and target:IsAlive() then
        local status_resist = target:GetStatusResistance() or 0
        target:AddNewModifier(caster, self, "modifier_mellstroy_meteor_slowed_debuff", {duration = stun_time * (1 - status_resist)})
        target:AddNewModifier(caster, self, "modifier_mellstroy_meteor_fired_debuff", {duration = fire_duration * (1 - status_resist)})
    end
end

modifier_mellstroy_meteors = class({})
function modifier_mellstroy_meteors:IsHidden() return true end
function modifier_mellstroy_meteors:IsPurgable() return false end
function modifier_mellstroy_meteors:OnCreated()
    if not IsServer() then return end
	self.k = 0
	self:StartIntervalThink(1.5)
	self:OnIntervalThink()
end

function modifier_mellstroy_meteors:OnRefresh()
    if not IsServer() then return end
    self.k = 0
end

function modifier_mellstroy_meteors:OnIntervalThink()
    if not IsServer() then return end
	local caster = self:GetParent()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not caster:IsAlive() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end
    self.k = (self.k or 0) % 5 + 1
    local eff = "particles/heroes/mellstroy/shared/mellstroy_meteors_projectile_" .. self.k .. ".vpcf"
    local forward_dir = caster:GetForwardVector()
    forward_dir.z = 0
    if forward_dir:Length2D() < 0.001 then
        forward_dir = Vector(1, 0, 0)
    else
        forward_dir = forward_dir:Normalized()
    end
    local angle_step = math.rad(45)
	ability.tartar = {}
    for i = 0, 7 do
        local angle = angle_step * i
        local cosA  = math.cos(angle)
        local sinA  = math.sin(angle)
        local vx = forward_dir.x * cosA - forward_dir.y * sinA
        local vy = forward_dir.x * sinA + forward_dir.y * cosA
        local dir2d = Vector(vx, vy, 0)
        local proj = {
            Ability             = ability,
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

modifier_mellstroy_meteor_slowed_debuff = class({})
function modifier_mellstroy_meteor_slowed_debuff:IsHidden() return false end
function modifier_mellstroy_meteor_slowed_debuff:IsPurgable() return true end

function modifier_mellstroy_meteor_slowed_debuff:OnCreated()
    local ability = self:GetAbility()
    self.ms_pct = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("ms_pct") or 0
end

function modifier_mellstroy_meteor_slowed_debuff:OnRefresh()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.ms_pct = ability:GetSpecialValueFor("ms_pct")
    end
end

function modifier_mellstroy_meteor_slowed_debuff:DeclareFunctions()
  	return {
    	MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
  	}
end

function modifier_mellstroy_meteor_slowed_debuff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("ms_pct")
    end
	return self.ms_pct or 0
end

modifier_mellstroy_meteor_fired_debuff = class({})
function modifier_mellstroy_meteor_fired_debuff:IsHidden() return false end
function modifier_mellstroy_meteor_fired_debuff:IsPurgable() return true end

function modifier_mellstroy_meteor_fired_debuff:OnCreated()
    if not IsServer() then return end
    local ability = self:GetAbility()
    self.think_damage = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("think_damage") or 0
	self:StartIntervalThink(1)
end

function modifier_mellstroy_meteor_fired_debuff:OnRefresh()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.think_damage = ability:GetSpecialValueFor("think_damage")
    end
end

function modifier_mellstroy_meteor_fired_debuff:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if not parent or parent:IsNull() or not parent:IsAlive() or not caster or caster:IsNull() then
        self:Destroy()
        return
    end
    local ability = self:GetAbility()
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    local dmg = valid_ability and valid_ability:GetSpecialValueFor("think_damage") or (self.think_damage or 0)
    local damageTable = {victim = parent, attacker = caster, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL, ability = valid_ability}
	ApplyDamage(damageTable)
end

function modifier_mellstroy_meteor_fired_debuff:GetEffectName()
	return "particles/units/heroes/hero_invoker/invoker_chaos_meteor_burn_debuff.vpcf"
end

function modifier_mellstroy_meteor_fired_debuff:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end