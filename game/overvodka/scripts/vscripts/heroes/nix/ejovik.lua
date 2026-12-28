LinkLuaModifier( "modifier_ejovik", "heroes/nix/ejovik", LUA_MODIFIER_MOTION_NONE )

ejovik = class({})

function ejovik:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/nix_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/heroes/nix/ejovik_roll.vpcf", context )
	PrecacheResource( "model", "models/nix/pc_nightmare_mushroom.vmdl", context )
end

function ejovik:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	EmitSoundOn( "ejovik", caster )
	caster:AddNewModifier( caster, self, "modifier_ejovik", { duration = self:GetSpecialValueFor( "duration" ) } )
end


modifier_ejovik = class({})

function modifier_ejovik:IsPurgable() return true end

function modifier_ejovik:OnCreated()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	self.shard = parent and not parent:IsNull() and parent:HasShard() or false
	self.armor = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "armor" ) or 0
	self._txData = self._txData or {}
	if not IsServer() then return end
	self:SetHasCustomTransmitterData( true )
	self:StartIntervalThink( 1 )
end

function modifier_ejovik:AddCustomTransmitterData()
	self._txData = self._txData or {}
	self._txData.armor = self.armor or 0
	return self._txData
end

function modifier_ejovik:HandleCustomTransmitterData( data )
	if not data then return end
	self.armor = tonumber( data.armor ) or 0
end

function modifier_ejovik:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() then return end
	self.shard = parent:HasShard()
	if not ability or ability:IsNull() then return end
	local armor_step = ability:GetSpecialValueFor( "armor" )
	if armor_step > 0 then
		self.armor = (self.armor or 0) + armor_step
		self:SendBuffRefreshToClients()
	end
end

function modifier_ejovik:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_EVASION_CONSTANT,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
		MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
		MODIFIER_PROPERTY_BONUS_DAY_VISION,
		MODIFIER_PROPERTY_BONUS_NIGHT_VISION,
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
	}
end

function modifier_ejovik:CheckState()
	local parent = self:GetParent()
	local has_shard = parent and not parent:IsNull() and parent:HasShard() or false
	return {
		[MODIFIER_STATE_ROOTED] = true,
		[MODIFIER_STATE_FORCED_FLYING_VISION] = true,
		[MODIFIER_STATE_DEBUFF_IMMUNE] = has_shard,
	}
end

function modifier_ejovik:GetModifierPhysicalArmorBonus()
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:HasShard() then return 0 end
	return self.armor or 0
end
function modifier_ejovik:GetBonusDayVision()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_vision" )
end
function modifier_ejovik:GetBonusNightVision()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_vision" )
end
function modifier_ejovik:GetModifierConstantManaRegen()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_mp" )
end
function modifier_ejovik:GetModifierAttackRangeBonus()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_range" )
end
function modifier_ejovik:GetModifierSpellAmplify_Percentage()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_mag" )
end
function modifier_ejovik:GetModifierMagicalResistanceBonus()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_resist" )
end
function modifier_ejovik:GetModifierEvasion_Constant()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "evasion" )
end
function modifier_ejovik:GetModifierAttackSpeedBonus_Constant()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return 0 end
	return ability:GetSpecialValueFor( "bonus_as" )
end
function modifier_ejovik:GetModifierModelChange()
	return "models/nix/pc_nightmare_mushroom.vmdl"
end

function modifier_ejovik:GetEffectName()
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:HasShard() then return end
	return "particles/heroes/nix/ejovik_roll.vpcf"
end

function modifier_ejovik:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
