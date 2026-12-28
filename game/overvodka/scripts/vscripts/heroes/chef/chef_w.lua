LinkLuaModifier("modifier_chef_w_active_regeneration", "heroes/chef/chef_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_chef_w", "heroes/chef/chef_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_chef_w_2", "heroes/chef/chef_w", LUA_MODIFIER_MOTION_NONE)

chef_w = class ({})

function chef_w:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/chef_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/econ/events/fall_2022/regen/fountain_regen_fall2022_lvl3.vpcf", context)
end

function chef_w:GetIntrinsicModifierName()
    return "modifier_chef_w"
end

function chef_w:GetCooldown(level)
    return self.BaseClass.GetCooldown(self, level)
end

function chef_w:GetCastRange(location, target)
    return self:GetSpecialValueFor("radius")
end

function chef_w:GetManaCost(level)
    return self.BaseClass.GetManaCost(self, level)
end

function chef_w:OnAbilityPhaseStart()
    if not IsServer() then return true end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        EmitSoundOn("chef_w", caster)
    end
    return true
end

function chef_w:OnAbilityPhaseInterrupted()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if caster and not caster:IsNull() then
        StopSoundOn("chef_w", caster)
    end
end

function chef_w:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local caster_loc = caster:GetAbsOrigin()
	local caster_team = caster:GetTeamNumber()
	local radius = self:GetSpecialValueFor("radius")
    local duration = self:GetSpecialValueFor("duration")
	local targets = FindUnitsInRadius( caster_team, caster_loc, nil, radius, DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO, DOTA_UNIT_TARGET_FLAG_INVULNERABLE, FIND_ANY_ORDER, false)
	for _, unit in ipairs(targets) do
		if unit and not unit:IsNull() and unit:IsAlive() then
			unit:AddNewModifier(caster, self, "modifier_chef_w_active_regeneration", {duration = duration})
		end
	end
end

modifier_chef_w_active_regeneration = class ({})

function modifier_chef_w_active_regeneration:IsPurgable() return false end
function modifier_chef_w_active_regeneration:IsHidden() return true end

function modifier_chef_w_active_regeneration:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MANA_REGEN_TOTAL_PERCENTAGE
	}
end

function modifier_chef_w_active_regeneration:GetModifierTotalPercentageManaRegen()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		return ability:GetSpecialValueFor("mana_regen_active")
	end
	return self.mana_regen_active or 0
end

function modifier_chef_w_active_regeneration:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.mana_regen_active = ability:GetSpecialValueFor("mana_regen_active")
	end
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	self.particle = ParticleManager:CreateParticle("particles/econ/events/fall_2022/regen/fountain_regen_fall2022_lvl3.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	self:AddParticle(self.particle, false, false, -1, false, false)
end

function modifier_chef_w_active_regeneration:OnRefresh()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.mana_regen_active = ability:GetSpecialValueFor("mana_regen_active")
	end
end

modifier_chef_w = class ({})

function modifier_chef_w:IsAura()
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return false end
	if parent.IsIllusion and parent:IsIllusion() then return false end
	return true
end
function modifier_chef_w:IsAuraActiveOnDeath() return false end
function modifier_chef_w:IsBuff() return true end
function modifier_chef_w:IsHidden() return true end
function modifier_chef_w:IsPermanent() return true end
function modifier_chef_w:IsPurgable() return false end

function modifier_chef_w:GetAuraRadius()
    return 20000
end

function modifier_chef_w:GetAuraSearchFlags()
    return DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES
end

function modifier_chef_w:GetAuraSearchTeam()
    return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_chef_w:GetAuraSearchType()
    return DOTA_UNIT_TARGET_HERO
end

function modifier_chef_w:GetModifierAura()
    return "modifier_chef_w_2"
end

modifier_chef_w_2 = class ({})

function modifier_chef_w_2:IsHidden() return false end
function modifier_chef_w_2:IsPurgable() return false end

function modifier_chef_w_2:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE
    }
end

function modifier_chef_w_2:GetModifierConstantManaRegen()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor("mana_regen_passive")
end

function modifier_chef_w_2:GetModifierSpellAmplify_Percentage()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor("spell_damage")
end