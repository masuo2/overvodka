LinkLuaModifier("modifier_visitor_r",           "heroes/pale_visitor/visitor_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_visitor_r_aura",      "heroes/pale_visitor/visitor_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_visitor_r_night_buff","heroes/pale_visitor/visitor_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_visitor_burn",        "heroes/pale_visitor/visitor_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_visitor_r_permanent", "heroes/pale_visitor/visitor_r", LUA_MODIFIER_MOTION_NONE)

visitor_r = class({})

function visitor_r:Precache(ctx)
    PrecacheResource("particle", "particles/econ/items/phoenix/phoenix_ti10_immortal/phoenix_ti10_fire_spirit_ground.vpcf", ctx)
	PrecacheResource("particle", "particles/units/heroes/hero_phoenix/phoenix_supernova_radiance.vpcf", ctx)
	PrecacheResource("particle", "particles/econ/items/batrider/crownfall_immortal/batrider_crownfall_immortal_stickynapalm_debuff.vpcf", ctx)
	PrecacheResource("particle", "particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_time_dialate_debuff.vpcf", ctx)
	PrecacheResource("soundfile", "soundevents/heroes/pale_visitor_sounds.vsndevts", ctx)
end

function visitor_r:GetIntrinsicModifierName()
    return "modifier_visitor_r_permanent"
end

function visitor_r:GetManaCost(level)
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return 0 end
	return caster:GetMaxMana() * self:GetSpecialValueFor("mana_perc_per_sec") * 0.01
end

function visitor_r:OnAbilityUpgrade( hAbility )
    if not IsServer() then return end
    local result = self.BaseClass.OnAbilityUpgrade( self, hAbility )
    if hAbility == self then
        local caster = self:GetCaster()
        if caster and not caster:IsNull() then
            local ability = caster:FindAbilityByName("visitor_d")
            if ability and not ability:IsNull() then
                ability:SetLevel(math.min(ability:GetMaxLevel(), ability:GetLevel() + 1))
            end
        end
    end
    return result
end

function visitor_r:OnToggle()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local toggle = self:GetToggleState()

	if toggle then
		self.modifier = caster:AddNewModifier(caster, self, "modifier_visitor_r", {})
		self:EndCooldown()
	else
		local mod = self.modifier
		if not mod or mod:IsNull() then
			mod = caster:FindModifierByName("modifier_visitor_r")
		end
		if mod and not mod:IsNull() then
			mod:Destroy()
		end
		self.modifier = nil
		self:UseResources(false, false, false, true)
	end
end

modifier_visitor_r = class({})

function modifier_visitor_r:IsHidden() return true end
function modifier_visitor_r:IsPurgable() return false end
function modifier_visitor_r:RemoveOnDeath() return true end

function modifier_visitor_r:OnCreated()
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	self.base_dmg = (self.ability and not self.ability:IsNull()) and self.ability:GetSpecialValueFor("damage_base") or 0
	self.hp_dmg_pct = (self.ability and not self.ability:IsNull()) and self.ability:GetSpecialValueFor("hp_damage_pct") or 0

	if not IsServer() then return end
	if not self.parent or self.parent:IsNull() or not self.ability or self.ability:IsNull() then
		self:Destroy()
		return
	end
	self.aura = self.parent:AddNewModifier(self.parent, self.ability, "modifier_visitor_r_aura", {})
	self.is_day = GameRules:IsDaytime()
	if self.is_day then
		EmitGlobalSound("visitor_day")
	else
		EmitGlobalSound("visitor_night")
	end
	self.first = true
	self:StartIntervalThink(1.0)
	self:OnIntervalThink()
end

function modifier_visitor_r:OnRefresh()
	self.ability = self:GetAbility()
	if self.ability and not self.ability:IsNull() then
		self.base_dmg = self.ability:GetSpecialValueFor("damage_base")
		self.hp_dmg_pct = self.ability:GetSpecialValueFor("hp_damage_pct")
	end
	if not IsServer() then return end
	if self.parent and not self.parent:IsNull() and self.ability and not self.ability:IsNull() then
		if not self.aura or self.aura:IsNull() then
			self.aura = self.parent:AddNewModifier(self.parent, self.ability, "modifier_visitor_r_aura", {})
		end
	end
end

function modifier_visitor_r:OnIntervalThink()
	if not IsServer() then return end
	local caster = self:GetParent()
	if not caster or caster:IsNull() or not caster:IsAlive() then
		self:Destroy()
		return
	end
	if not self.ability or self.ability:IsNull() then
		self:Destroy()
		return
	end

	local mana_cost = caster:GetMaxMana() * self.ability:GetSpecialValueFor("mana_perc_per_sec") * 0.01
	if not self.first then
		if caster:GetMana() < mana_cost then
			if self.ability:GetToggleState() then
				self.ability:ToggleAbility()
			end
			if not self:IsNull() then
				self:Destroy()
			end
			return
		end
		caster:Script_ReduceMana(mana_cost, self.ability)
	end

	self.base_dmg = self.ability:GetSpecialValueFor("damage_base")
	self.hp_dmg_pct = self.ability:GetSpecialValueFor("hp_damage_pct")

	local is_day = GameRules:IsDaytime()
	if is_day ~= self.is_day then
		self.is_day = is_day
	end

	if is_day then
		local units = FindUnitsInRadius(
			caster:GetTeamNumber(),
			caster:GetAbsOrigin(),
			nil,
			self.ability:GetSpecialValueFor("radius"),
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO,
			DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
			FIND_ANY_ORDER,
			false
		)
		local burn_kv = {duration = 1.1}
		local damage_table = {
			attacker = caster,
			damage_type = DAMAGE_TYPE_PURE,
			damage_flags = DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION,
			ability = self.ability
		}
		for _,u in pairs(units) do
			if u and not u:IsNull() then
				if u:IsAlive() then
					if self.first then
						local p = ParticleManager:CreateParticle("particles/econ/items/phoenix/phoenix_ti10_immortal/phoenix_ti10_fire_spirit_ground.vpcf", PATTACH_ABSORIGIN_FOLLOW, u)
						ParticleManager:SetParticleControl(p, 0, u:GetAbsOrigin())
						ParticleManager:SetParticleControl(p, 3, u:GetAbsOrigin())
						ParticleManager:ReleaseParticleIndex(p)
					end
					u:AddNewModifier(caster, self.ability, "modifier_visitor_burn", burn_kv)
					local dmg = self.base_dmg + u:GetMaxHealth() * self.hp_dmg_pct * 0.01
					damage_table.victim = u
					damage_table.damage = dmg
					ApplyDamage(damage_table)
				end
			end
		end
	end
	if self.first then
		self.first = false
	end
end

function modifier_visitor_r:OnDestroy()
	if not IsServer() then return end
	StopGlobalSound("visitor_day")
	StopGlobalSound("visitor_night")
	if self.aura and not self.aura:IsNull() then
		self.aura:Destroy()
        self.aura = nil
	end
end


modifier_visitor_r_permanent = class({})

function modifier_visitor_r_permanent:IsPurgable()    return false end
function modifier_visitor_r_permanent:RemoveOnDeath() return false end

function modifier_visitor_r_permanent:IsHidden()
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return true end
    return ability:GetSpecialValueFor("kill_bonuses_enable") == 0
end

function modifier_visitor_r_permanent:OnCreated()
    self.ability = self:GetAbility()
    self.parent  = self:GetParent()

    self.hp_regen_bonus   = 0
    self.mana_regen_bonus = 0

    if not IsServer() then return end

    self:SetHasCustomTransmitterData(true)
end

function modifier_visitor_r_permanent:AddCustomTransmitterData()
    self._txData = self._txData or {}
    self._txData.hp = self.hp_regen_bonus or 0
    self._txData.mana = self.mana_regen_bonus or 0
    return self._txData
end

function modifier_visitor_r_permanent:HandleCustomTransmitterData(data)
    if not data then return end
    self.hp_regen_bonus = data.hp or 0
    self.mana_regen_bonus = data.mana or 0
end

function modifier_visitor_r_permanent:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
        MODIFIER_EVENT_ON_DEATH,
    }
end

function modifier_visitor_r_permanent:GetModifierConstantHealthRegen()
    return self.hp_regen_bonus or 0
end

function modifier_visitor_r_permanent:GetModifierConstantManaRegen()
    return self.mana_regen_bonus or 0
end

function modifier_visitor_r_permanent:OnDeath(params)
    if not IsServer() then return end
    if not self.ability or self.ability:IsNull() then return end
    if self.ability:GetSpecialValueFor("kill_bonuses_enable") <= 0 then return end

    if not params.unit or params.unit:IsNull() then return end
    if not params.unit:IsRealHero() or params.unit:IsIllusion() then return end

    if not self.parent or self.parent:IsNull() then return end
    if params.attacker ~= self.parent then return end
    if params.inflictor ~= self.ability then return end

    if params.unit == self.parent then
        StopGlobalSound("visitor_day")
	    StopGlobalSound("visitor_night")
    end
    --print(params.unit:GetUnitName(), params.attacker:GetUnitName(), params.inflictor:GetAbilityName())

    if params.unit:GetTeamNumber() ~= self.parent:GetTeamNumber() then
        self.hp_regen_bonus   = self.hp_regen_bonus   + self.ability:GetSpecialValueFor("bonus_hp_regen_enemy")
        self.mana_regen_bonus = self.mana_regen_bonus + self.ability:GetSpecialValueFor("bonus_mana_regen_enemy")
    else
        self.hp_regen_bonus   = self.hp_regen_bonus   - self.ability:GetSpecialValueFor("penalty_hp_regen_ally")
        self.mana_regen_bonus = self.mana_regen_bonus - self.ability:GetSpecialValueFor("penalty_mana_regen_ally")
    end

    self:SetStackCount(math.floor(self.hp_regen_bonus or 0))
    self:SendBuffRefreshToClients()
end



modifier_visitor_burn = class({})

function modifier_visitor_burn:IsPurgable() return false end
function modifier_visitor_burn:IsHidden() return true end

function modifier_visitor_burn:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then return end
	local p = ParticleManager:CreateParticle("particles/units/heroes/hero_phoenix/phoenix_supernova_radiance.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControl(p, 0, parent:GetAbsOrigin())
	ParticleManager:SetParticleControl(p, 1, caster:GetAbsOrigin())
	self:AddParticle(p, false, false, -1, false, false)
end

modifier_visitor_r_aura = class({})

function modifier_visitor_r_aura:IsHidden() return true end
function modifier_visitor_r_aura:IsPurgable() return false end
function modifier_visitor_r_aura:IsAura() return true end

function modifier_visitor_r_aura:GetAuraRadius()
    if not IsServer() then return 0 end
    if GameRules:IsDaytime() then
        return 0
    end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return 0 end
    return ability:GetSpecialValueFor("radius")
end

function modifier_visitor_r_aura:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function modifier_visitor_r_aura:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO
end

function modifier_visitor_r_aura:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_NONE
end

function modifier_visitor_r_aura:GetModifierAura()
    return "modifier_visitor_r_night_buff"
end

function modifier_visitor_r_aura:GetAuraEntityReject( unit )
	if not IsServer() then return false end
	if GameRules:IsDaytime() then
		return true
	end
	return false
end

modifier_visitor_r_night_buff = class({})

function modifier_visitor_r_night_buff:IsDebuff()
    local parent = self:GetParent()
    local caster = self:GetCaster()
    if parent and not parent:IsNull() and caster and not caster:IsNull() then
        return parent:GetTeamNumber() ~= caster:GetTeamNumber()
    end
    return true
end
function modifier_visitor_r_night_buff:IsPurgable() return false end

function modifier_visitor_r_night_buff:OnCreated()
    self.ability = self:GetAbility()
    self.caster  = self:GetCaster()
    self.parent  = self:GetParent()

    self.vision_bonus   = 0
    self.hp_regen_bonus = 0
    self.ms_bonus       = 0
    self.mult           = -1

    if not self.ability or self.ability:IsNull() then return end

    self.vision_bonus   = self.ability:GetSpecialValueFor("vision_bonus")
    self.hp_regen_bonus = self.ability:GetSpecialValueFor("hp_regen_bonus")
    self.ms_bonus       = self.ability:GetSpecialValueFor("ms_bonus")

    self.mult = 1
    if self.parent and not self.parent:IsNull() and self.caster and not self.caster:IsNull() then
        if self.parent:GetTeamNumber() ~= self.caster:GetTeamNumber() then
            self.mult = -1
        end
    end
end

function modifier_visitor_r_night_buff:OnRefresh()
    self:OnCreated()
end

function modifier_visitor_r_night_buff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_BONUS_NIGHT_VISION,
        MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE,
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_visitor_r_night_buff:GetBonusNightVision()
    return (self.vision_bonus or 0) * (self.mult or 0)
end

function modifier_visitor_r_night_buff:GetModifierHPRegenAmplify_Percentage()
    return (self.hp_regen_bonus or 0) * (self.mult or 0)
end

function modifier_visitor_r_night_buff:GetModifierMoveSpeedBonus_Percentage()
    return (self.ms_bonus or 0) * (self.mult or 0)
end

function modifier_visitor_r_night_buff:GetEffectName()
	if (self.mult or -1) < 0 then
		return "particles/econ/items/batrider/crownfall_immortal/batrider_crownfall_immortal_stickynapalm_debuff.vpcf"
	end
    return "particles/econ/items/faceless_void/faceless_void_arcana/faceless_void_arcana_time_dialate_debuff.vpcf"
end

function modifier_visitor_r_night_buff:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
