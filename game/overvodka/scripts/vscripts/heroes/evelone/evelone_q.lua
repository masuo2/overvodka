LinkLuaModifier("modifier_evelone_q", "heroes/evelone/evelone_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_q_damage", "heroes/evelone/evelone_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_q_debuff", "heroes/evelone/evelone_q", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_evelone_q_shard", "heroes/evelone/evelone_q", LUA_MODIFIER_MOTION_NONE)

evelone_q = class({})

function evelone_q:Spawn()
    if CustomIndicator then
        CustomIndicator:RegisterLinear(self, { range = "range", radius = "hit_radius", clamp_to_cursor = true })
    end
end

function evelone_q:Precache(context)
    PrecacheResource( "particle", "particles/heroes/evelone/evelone_q_movement.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/evelone/evelone_q_impact.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/evelone/evelone_q_cast.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/evelone/evelone_q_cast_ultimate.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/evelone/evelone_q_movement_ultimate.vpcf", context )
    PrecacheResource( "particle", "particles/heroes/evelone/evelone_q_impact_ultimate.vpcf", context )
    PrecacheResource("soundfile", "soundevents/heroes/evelone_sounds.vsndevts", context)
end

function evelone_q:GetCooldown(level)
    return self.BaseClass.GetCooldown( self, level )
end

function evelone_q:GetCastRange(location, target)
    if IsClient() then
        return self:GetSpecialValueFor("range")
    end
    return self.BaseClass.GetCastRange(self, location, target)
end

function evelone_q:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function evelone_q:GetIntrinsicModifierName()
    return "modifier_evelone_q_shard"
end

function evelone_q:OnAbilityUpgrade( hAbility )
	if not IsServer() then return end
	self.BaseClass.OnAbilityUpgrade( self, hAbility )
	self:EnableAbilityChargesOnTalentUpgrade( hAbility, "special_bonus_unique_evelone_8" )
end


modifier_evelone_q_shard = class({})

function modifier_evelone_q_shard:IsHidden()
    return true
end

function modifier_evelone_q_shard:IsPurgable()
    return false
end

function modifier_evelone_q_shard:DestroyOnExpire()
    return false
end

function modifier_evelone_q_shard:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_HERO_KILLED
    }
end

function modifier_evelone_q_shard:OnHeroKilled( params )
    if not IsServer() then return end
    local parent = self:GetParent()
    local ability = self:GetAbility()
    local target = params and params.target
    local attacker = params and params.attacker
    if not parent or parent:IsNull() or not ability or ability:IsNull() then return end
    if not target or target:IsNull() or not attacker or attacker:IsNull() then return end
    if parent == attacker and target:GetTeamNumber() ~= parent:GetTeamNumber() then
        if parent:IsIllusion() then return end
        if not parent:HasShard() then return end
        local level = ability:GetLevel()
        if level < 1 then return end
        local max_charges = ability:GetMaxAbilityCharges(level)
        if max_charges > 0 then
            local cur_charges = ability:GetCurrentAbilityCharges()
            if max_charges > cur_charges then
                ability:SetCurrentAbilityCharges(cur_charges + 1)
            end
            if ability:GetCurrentAbilityCharges() >= max_charges then
                ability:RefreshCharges()
            end
        else
            ability:EndCooldown()
        end
    end
end

function evelone_q:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    local origin = caster:GetAbsOrigin()
    local point = self:GetCursorPosition()
    local direction = point - origin
    direction.z = 0
    local length = direction:Length2D()
    if length < 1 then
        direction = caster:GetForwardVector()
        direction.z = 0
        if direction:Length2D() < 0.001 then
            direction = Vector(1, 0, 0)
        else
            direction = direction:Normalized()
        end
        length = 1
    else
        direction = direction:Normalized()
    end

    local speed = self:GetSpecialValueFor("speed")
    if speed <= 0 then speed = 2000 end
    local range = self:GetSpecialValueFor("range")
    local distance = math.min(length, range)
    local duration = math.max(distance / speed, FrameTime())

    caster:AddNewModifier(caster, self, "modifier_evelone_q", {duration = duration})
    caster:AddNewModifier(
        caster,
        self,
        "modifier_generic_knockback_lua",
        {
            direction_x = direction.x,
            direction_y = direction.y,
            distance = distance,
            duration = duration,
        }
    )

    local sound_idx = self._sound_idx or 0
    if sound_idx == 0 then
        caster:EmitSound("evelone_q_1")
        self._sound_idx = 1
    elseif sound_idx == 1 then
        caster:EmitSound("evelone_q_2")
        self._sound_idx = 2
    else
        caster:EmitSound("evelone_q_3")
        self._sound_idx = 0
    end
end

modifier_evelone_q = class({})
function modifier_evelone_q:IsPurgable() return false end
function modifier_evelone_q:IsHidden() return true end
function modifier_evelone_q:IsAura() return true end
function modifier_evelone_q:GetAuraDuration() return 0 end
function modifier_evelone_q:GetAuraSearchTeam() return DOTA_UNIT_TARGET_TEAM_ENEMY end
function modifier_evelone_q:GetAuraSearchType() return DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO end
function modifier_evelone_q:GetAuraSearchFlags() return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES end
function modifier_evelone_q:GetModifierAura() return "modifier_evelone_q_damage" end
function modifier_evelone_q:GetAuraRadius()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("hit_radius")
    end
    return self.hit_radius or 0
end

function modifier_evelone_q:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.hit_radius = ability:GetSpecialValueFor("hit_radius")
        self.damage = ability:GetSpecialValueFor("base_damage")
        self.percent_damage = ability:GetSpecialValueFor("attack_damage")
    else
        self.hit_radius = 0
        self.damage = 0
        self.percent_damage = 0
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local effect
    if parent:HasModifier("modifier_evelone_r") then
        effect = ParticleManager:CreateParticle("particles/heroes/evelone/evelone_q_cast_ultimate.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    else
        effect = ParticleManager:CreateParticle("particles/heroes/evelone/evelone_q_cast.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    end
    ParticleManager:SetParticleControl(effect, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(effect)
end

function modifier_evelone_q:OnRefresh()
    self:OnCreated()
end

function modifier_evelone_q:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE,
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
	}
	return funcs
end

function modifier_evelone_q:GetModifierDamageOutgoing_Percentage( params )
	if IsServer() then
		return self.percent_damage or 0
	end
end

function modifier_evelone_q:GetModifierPreAttack_BonusDamage( params )
	if IsServer() then
		local denom = 100 + (self.percent_damage or 0)
		if denom == 0 then return 0 end
		return (self.damage or 0) * 100 / denom
	end
end

function modifier_evelone_q:GetEffectName()
    local parent = self:GetParent()
    if parent and not parent:IsNull() and parent:HasModifier("modifier_evelone_r") then
        return "particles/heroes/evelone/evelone_q_movement_ultimate.vpcf"
    end
    return "particles/heroes/evelone/evelone_q_movement.vpcf"
end

function modifier_evelone_q:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
    if parent:IsAlive() then
        ExecuteOrderFromTable({
            UnitIndex = parent:entindex(),
            OrderType = DOTA_UNIT_ORDER_ATTACK_MOVE,
            Position = parent:GetAbsOrigin(),
            Queue = true,
        })
    end
end

modifier_evelone_q_damage = class({})
function modifier_evelone_q_damage:IsPurgable() return false end
function modifier_evelone_q_damage:IsHidden() return true end

function modifier_evelone_q_damage:OnCreated()
	if not IsServer() then return end
    local parent = self:GetParent()
    local caster = self:GetCaster()
    local ability = self:GetAbility()
    if not parent or parent:IsNull() or not caster or caster:IsNull() or not ability or ability:IsNull() then return end
    if not parent:IsAlive() then return end
	local duration = ability:GetSpecialValueFor("duration")
    if not parent:IsDebuffImmune() then
        local debuff_duration = duration * (1 - parent:GetStatusResistance())
        if debuff_duration > 0 then
            parent:AddNewModifier(caster, ability, "modifier_evelone_q_debuff", { duration = debuff_duration })
        end
    end
    local hit_blood
    if caster:HasModifier("modifier_evelone_r") then
        hit_blood = ParticleManager:CreateParticle("particles/heroes/evelone/evelone_q_impact_ultimate.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    else
        hit_blood = ParticleManager:CreateParticle("particles/heroes/evelone/evelone_q_impact.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    end
    ParticleManager:SetParticleControl(hit_blood, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(hit_blood)
	parent:EmitSound("evelone_q_knife")
    if caster:IsAlive() and parent:IsAlive() then
        caster:PerformAttack(parent, true, true, true, true, false, false, true)
    end
end

modifier_evelone_q_debuff = class({})

function modifier_evelone_q_debuff:IsPurgable()
    return true
end

function modifier_evelone_q_debuff:OnCreated()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.armor = ability:GetSpecialValueFor("armor")
        self.slowing = ability:GetSpecialValueFor("slowing")
    else
        self.armor = 0
        self.slowing = 0
    end
end

function modifier_evelone_q_debuff:OnRefresh()
    self:OnCreated()
end

function modifier_evelone_q_debuff:DeclareFunctions()
    local funcs = 
    {
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
    return funcs
end

function modifier_evelone_q_debuff:GetModifierPhysicalArmorBonus()
    return self.armor or 0
end

function modifier_evelone_q_debuff:GetModifierMoveSpeedBonus_Percentage()
    return self.slowing or 0
end