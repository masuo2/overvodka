LinkLuaModifier("modifier_item_overvodka_bottle_heal", "items/item_overvodka_bottle", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_overvodka_bottle_icon_controller", "items/item_overvodka_bottle", LUA_MODIFIER_MOTION_NONE)

local BOTTLE_RUNE_ICON = {
	amplify_damage = "amplify_damage",
	haste          = "haste",
	regen          = "regeneration",
	illusion       = "illusion",
	shield         = "shield",
	invis          = "invisibility",
	arcane         = "arcane",
}

item_overvodka_bottle = class({})

function item_overvodka_bottle:GetIntrinsicModifierName()
	return "modifier_item_overvodka_bottle_icon_controller"
end

function item_overvodka_bottle:Spawn()
	if not IsServer() then return end
	self.StoredRune = nil
	self.nextChargeRestoreTime = nil
end

function item_overvodka_bottle:GetBehavior()
	local behavior = bit.bor(
		DOTA_ABILITY_BEHAVIOR_IMMEDIATE,
		DOTA_ABILITY_BEHAVIOR_NO_TARGET,
		DOTA_ABILITY_BEHAVIOR_OPTIONAL_UNIT_TARGET
	)

	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		local player_id = caster:GetPlayerOwnerID()
		if player_id ~= nil and OvervodkaInput and OvervodkaInput:IsCtrlDown(player_id) then
			behavior = bit.bor(behavior, DOTA_ABILITY_BEHAVIOR_UNIT_TARGET)
		end
	end

	return behavior
end

function item_overvodka_bottle:GetAbilityTargetTeam()
	return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function item_overvodka_bottle:GetAbilityTargetType()
	return DOTA_UNIT_TARGET_HERO
end

function item_overvodka_bottle:GetAbilityTargetFlags()
	return DOTA_UNIT_TARGET_FLAG_PLAYER_CONTROLLED
end

function item_overvodka_bottle:GetCastRange(location, target)
	local range = self:GetSpecialValueFor("cast_range")
	if not range or range <= 0 then range = 350 end
	return range
end

function item_overvodka_bottle:_IsUsable()
	if self.StoredRune then return true end
	if self:GetCurrentCharges() > 0 then return true end
	return false
end

function item_overvodka_bottle:CastFilterResult()
	local caster = self:GetCaster()
	if not caster then
		return UF_FAIL_CUSTOM
	end
	if not IsServer() then return end
	if self:_IsUsable() then
		return UF_SUCCESS
	end
	return UF_FAIL_CUSTOM
end

function item_overvodka_bottle:GetCustomCastError()
	local caster = self:GetCaster()
	if not caster then
		return "#overvodka_bottle_no_charges"
	end
	if not IsServer() then return end
	if not self:_IsUsable() then
		return "#overvodka_bottle_no_charges"
	end
end

function item_overvodka_bottle:_IsAllyHeroTarget(target)
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return false end
	if not target or target:IsNull() then return false end
	if target:GetTeamNumber() ~= caster:GetTeamNumber() then return false end
	if not target:IsHero() then return false end
	return true
end

function item_overvodka_bottle:CastFilterResultTarget(target)
	if not self:_IsAllyHeroTarget(target) then
		return UF_FAIL_CUSTOM
	end
	if not self:_IsUsable() then
		return UF_FAIL_CUSTOM
	end
	return UF_SUCCESS
end

function item_overvodka_bottle:GetCustomCastErrorTarget(target)
	if not self:_IsAllyHeroTarget(target) then
		return "#overvodka_bottle_only_allies"
	end
	if not self:_IsUsable() then
		return "#overvodka_bottle_no_charges"
	end
end

function item_overvodka_bottle:OnSpellStart()
	if not IsServer() then return end

	local caster = self:GetCaster()
    local target = self:GetCursorTarget()

    if not self:_IsAllyHeroTarget(target) then
        target = caster
    end

	if self.StoredRune then
		local rune = self.StoredRune
		self:ClearStorageRune()
		if OvervodkaRunes and OvervodkaRunes.ActivateRune then
			OvervodkaRunes:ActivateRune(target, rune, true, self:GetSpecialValueFor("rune_duration_pct"))
		end
		self:SetCurrentCharges(self:GetSpecialValueFor("max_charges"))
		EmitSoundOn("Bottle.Open", target)
		return
	end

	local charges = self:GetCurrentCharges()
	if charges <= 0 then return end

	self:SetCurrentCharges(charges - 1)
	target:AddNewModifier(caster, self, "modifier_item_overvodka_bottle_heal", { duration = self:GetSpecialValueFor("restore_time") })
	EmitSoundOn("Bottle.Drink", target)
end

function item_overvodka_bottle:SetStorageRune(runeName)
	if not IsServer() then return end

	self.StoredRune = runeName
	self:SetCurrentCharges(self:GetSpecialValueFor("max_charges"))
	self.nextChargeRestoreTime = nil
	self:_PushIconUpdate()

	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		EmitSoundOn("Bottle.Cork", caster)
		EmitSoundOn("overvodka_bottle", caster)
	end
end

function item_overvodka_bottle:ClearStorageRune()
	if not IsServer() then return end
	self.StoredRune = nil
	self:_PushIconUpdate()
end

function item_overvodka_bottle:OnOwnerSpawnedOrEquippedRefillThink()
	if not IsServer() then return end
	if self.StoredRune then return end

	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local maxCharges = self:GetSpecialValueFor("max_charges")
	if self:GetCurrentCharges() >= maxCharges then
		self.nextChargeRestoreTime = nil
		return
	end

	if caster:HasModifier("modifier_fountain_aura_effect_lua") then
		self:SetCurrentCharges(maxCharges)
		self.nextChargeRestoreTime = nil
		return
	end

	self:PassiveChargeRestoreThink(maxCharges)
end

function item_overvodka_bottle:PassiveChargeRestoreThink(maxCharges)
	local charges = self:GetCurrentCharges() or 0
	if charges >= maxCharges then
		self.nextChargeRestoreTime = nil
		return
	end

	local restoreInterval = self:GetSpecialValueFor("charge_restore_interval")
	if restoreInterval <= 0 then restoreInterval = 30 end

	local now = GameRules:GetGameTime()
	if not self.nextChargeRestoreTime then
		self.nextChargeRestoreTime = now + restoreInterval
		return
	end

	if now < self.nextChargeRestoreTime then return end

	self:SetCurrentCharges(math.min(charges + 1, maxCharges))
	self:_PushIconUpdate()

	if self:GetCurrentCharges() < maxCharges then
		self.nextChargeRestoreTime = now + restoreInterval
	else
		self.nextChargeRestoreTime = nil
	end
end

function item_overvodka_bottle:GetAbilityTextureName()
	local suffix = self:_GetStoredRuneIconSuffix()
	if suffix then
		return "overvodka_bottle_" .. suffix
	end

	local charges = self:GetCurrentCharges() or 0
	if charges < 0 then charges = 0 end
	if charges > 3 then charges = 3 end
	return "overvodka_bottle_" .. charges
end

function item_overvodka_bottle:_GetStoredRuneIconSuffix()
	if self.StoredRune then
		return BOTTLE_RUNE_ICON[self.StoredRune]
	end
	return nil
end

function item_overvodka_bottle:_GetController()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return nil end
	if not caster.FindAllModifiersByName then return nil end
	for _, mod in pairs(caster:FindAllModifiersByName("modifier_item_overvodka_bottle_icon_controller")) do
		if mod:GetAbility() == self then
			return mod
		end
	end
	return nil
end

function item_overvodka_bottle:_PushIconUpdate()
	if not IsServer() then return end
	local ctrl = self:_GetController()
	if ctrl then
		ctrl:SendBuffRefreshToClients()
	end
end

modifier_item_overvodka_bottle_heal = class({})

function modifier_item_overvodka_bottle_heal:IsHidden() return false end
function modifier_item_overvodka_bottle_heal:IsPurgable() return false end

function modifier_item_overvodka_bottle_heal:OnCreated()
	local ability = self:GetAbility()
	local restore_time = ability and ability:GetSpecialValueFor("restore_time") or 2.7
	if restore_time <= 0 then restore_time = 2.7 end
	self.hp_per_sec = (ability and ability:GetSpecialValueFor("health_restore") or 0) / restore_time
	self.mp_per_sec = (ability and ability:GetSpecialValueFor("mana_restore") or 0) / restore_time
	if not IsServer() then return end
	local p = ParticleManager:CreateParticle("particles/econ/events/fall_2021/bottle_fall_2021.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
	self:AddParticle(p, false, false, -1, false, false)
end

function modifier_item_overvodka_bottle_heal:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
		MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
	}
end

function modifier_item_overvodka_bottle_heal:GetModifierConstantHealthRegen()
	return self.hp_per_sec or 0
end

function modifier_item_overvodka_bottle_heal:GetModifierConstantManaRegen()
	return self.mp_per_sec or 0
end

modifier_item_overvodka_bottle_icon_controller = class({})

function modifier_item_overvodka_bottle_icon_controller:IsHidden() return true end
function modifier_item_overvodka_bottle_icon_controller:IsPurgable() return false end
function modifier_item_overvodka_bottle_icon_controller:RemoveOnDeath() return false end
function modifier_item_overvodka_bottle_icon_controller:GetAttributes()
	return MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_overvodka_bottle_icon_controller:OnCreated()
	if not IsServer() then return end

	self:SetHasCustomTransmitterData(true)

	local ability = self:GetAbility()
	local interval = ability and ability:GetSpecialValueFor("fountain_refill_interval") or 0.5
	if interval <= 0 then interval = 0.5 end
	self:StartIntervalThink(interval)

	self:SendBuffRefreshToClients()
end

function modifier_item_overvodka_bottle_icon_controller:AddCustomTransmitterData()
	local ability = self:GetAbility()
	return { rune = (ability and ability.StoredRune) or "" }
end

function modifier_item_overvodka_bottle_icon_controller:HandleCustomTransmitterData(data)
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		local rune = data and data.rune
		if rune == "" then rune = nil end
		ability.StoredRune = rune
	end
end

function modifier_item_overvodka_bottle_icon_controller:OnIntervalThink()
	if not IsServer() then return end
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		if ability.OnOwnerSpawnedOrEquippedRefillThink then
			ability:OnOwnerSpawnedOrEquippedRefillThink()
		end
		self:SendBuffRefreshToClients()
	end
end
