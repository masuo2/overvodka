LinkLuaModifier("modifier_kolyan_q", "heroes/kolyan/kolyan_q", LUA_MODIFIER_MOTION_NONE)

kolyan_q = class({})

function kolyan_q:Precache(context)
    PrecacheResource("particle", "particles/heroes/kolyan/kolyan_q_buff.vpcf", context)
    PrecacheResource("particle", "particles/econ/items/axe/axe_weapon_bloodchaser/axe_attack_blur_counterhelix_bloodchaser.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_chen/chen_hand_of_god_aura_body_magic_immune.vpcf", context)
	PrecacheResource("soundfile", "soundevents/heroes/kolyan_sounds.vsndevts", context)
end

function kolyan_q:GetCastRange(location, target)
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return 0 end
	local cast_range = caster:Script_GetAttackRange()
    if not caster:HasModifier("modifier_kolyan_q") then
        local bonus_range = self:GetSpecialValueFor("bonus_attack_range")
        cast_range = cast_range + bonus_range
    end
	return cast_range
end

function kolyan_q:GetChannelTime()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasShard() then
        return 0
    end
    return self:GetSpecialValueFor("duration")
end

function kolyan_q:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local duration = self:GetSpecialValueFor("duration")
	EmitSoundOn("kolyan_q", caster)
	caster:AddNewModifier(caster, self, "modifier_kolyan_q", {duration = duration})
end

function kolyan_q:OnChannelFinish(interrupted)
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
	if caster:HasShard() then return end
    if interrupted then
        caster:RemoveModifierByName("modifier_kolyan_q")
		StopSoundOn("kolyan_q", caster)
        return
    end

    local mod = caster:FindModifierByName("modifier_kolyan_q")
    if mod and not mod:IsNull() then
        mod:Destroy()
    end
end

modifier_kolyan_q = class({})

function modifier_kolyan_q:IsPurgable()
	return false
end

function modifier_kolyan_q:IsHidden()
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return true end
    return (not caster:HasShard())
end

function modifier_kolyan_q:UpdateValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.attack_interval = ability:GetSpecialValueFor("attack_interval")
		self.bonus_attack_range = ability:GetSpecialValueFor("bonus_attack_range")
		self.attack_damage = ability:GetSpecialValueFor("attack_damage")
		self.immune = ability:GetSpecialValueFor("immune")
		self.movespeed = ability:GetSpecialValueFor("movespeed")
	else
		self.attack_interval = self.attack_interval or 0.5
		self.bonus_attack_range = self.bonus_attack_range or 0
		self.attack_damage = self.attack_damage or 0
		self.immune = self.immune or 0
		self.movespeed = self.movespeed or 0
	end
	if self.attack_interval <= 0 then
		self.attack_interval = 0.5
	end
end

function modifier_kolyan_q:OnCreated( kv )
	self:UpdateValues()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle = ParticleManager:CreateParticle("particles/heroes/kolyan/kolyan_q_buff.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
	self:AddParticle( particle, false, false, -1, false, false )
	if self.immune > 0 then
		self.has_immune_particle = true
		local immune_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_chen/chen_hand_of_god_aura_body_magic_immune.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
		ParticleManager:SetParticleControl(immune_particle, 0, parent:GetAbsOrigin())
		ParticleManager:SetParticleControl(immune_particle, 1, parent:GetAbsOrigin())
		self:AddParticle( immune_particle, false, false, -1, false, false )
	end
	self:StartIntervalThink(self.attack_interval)
    self:OnIntervalThink()
end

function modifier_kolyan_q:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsAlive() then
		self:Destroy()
		return
	end
	if parent:IsStunned() or parent:IsSilenced() then
		self:Destroy()
		return
	end
	local enemies = FindUnitsInRadius( parent:GetTeamNumber(), parent:GetAbsOrigin(), nil, parent:Script_GetAttackRange(), DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_ALL, DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE, FIND_ANY_ORDER, false )
	if #enemies <= 0 then return end
	local valid_enemies = {}
	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsAttackImmune() and not enemy:IsInvulnerable() and not enemy:IsOutOfGame() then
			valid_enemies[#valid_enemies + 1] = enemy
		end
	end
	if #valid_enemies <= 0 then return end
    local particle = ParticleManager:CreateParticle("particles/econ/items/axe/axe_weapon_bloodchaser/axe_attack_blur_counterhelix_bloodchaser.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
    ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(particle)
    for _, enemy in ipairs(valid_enemies) do
        if not parent or parent:IsNull() or not parent:IsAlive() or self:IsNull() then break end
        if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsAttackImmune() and not enemy:IsInvulnerable() and not enemy:IsOutOfGame() then
            parent:PerformAttack(enemy, false, true, true, false, false, false, false)
        end
    end
end

function modifier_kolyan_q:DeclareFunctions()
	local funcs = 
	{
		MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE,
		MODIFIER_PROPERTY_FIXED_ATTACK_RATE,
		MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
		MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
	local parent = self:GetParent()
	if parent and not parent:IsNull() and parent:HasShard() then
		funcs[#funcs + 1] = MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE
	end
	return funcs
end

function modifier_kolyan_q:GetModifierMoveSpeed_Absolute()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("movespeed")
    end
    return self.movespeed or 0
end

function modifier_kolyan_q:GetModifierDamageOutgoing_Percentage()
	if IsServer() then
		return self.attack_damage or 0
	end
end

function modifier_kolyan_q:GetModifierMagicalResistanceBonus()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		return ability:GetSpecialValueFor("immune")
	end
	return self.immune or 0
end

function modifier_kolyan_q:GetModifierFixedAttackRate()
	return self.attack_interval or 0.5
end

function modifier_kolyan_q:GetModifierAttackRangeBonus()
	return self.bonus_attack_range or 0
end

function modifier_kolyan_q:GetOverrideAnimation()
	return ACT_DOTA_CAST_ABILITY_1
end

function modifier_kolyan_q:CheckState()
	local immune = self.immune or 0
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		immune = ability:GetSpecialValueFor("immune")
	end
	return 
	{
		[MODIFIER_STATE_DISARMED] = true,
		[MODIFIER_STATE_DEBUFF_IMMUNE] = (immune > 0),
	}
end

function modifier_kolyan_q:OnRefresh( kv )
	self:UpdateValues()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() and self.immune > 0 and not self.has_immune_particle then
		self.has_immune_particle = true
		local immune_particle = ParticleManager:CreateParticle("particles/units/heroes/hero_chen/chen_hand_of_god_aura_body_magic_immune.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
		ParticleManager:SetParticleControl(immune_particle, 0, parent:GetAbsOrigin())
		ParticleManager:SetParticleControl(immune_particle, 1, parent:GetAbsOrigin())
		self:AddParticle( immune_particle, false, false, -1, false, false )
	end
	self:StartIntervalThink(self.attack_interval)
end

function modifier_kolyan_q:OnDestroy()
	if not IsServer() then return end
	self:StartIntervalThink(-1)
end