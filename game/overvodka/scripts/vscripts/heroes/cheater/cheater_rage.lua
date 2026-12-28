LinkLuaModifier( "modifier_cheater_rage", "heroes/cheater/cheater_rage", LUA_MODIFIER_MOTION_NONE )

cheater_rage = class({})

function cheater_rage:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/cheater_sounds.vsndevts", context)
end

function cheater_rage:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local duration = self:GetSpecialValueFor( "duration" )
	caster:AddNewModifier(caster, self, "modifier_cheater_rage", {duration = duration})
	EmitSoundOn( "scar_start", caster )
end


modifier_cheater_rage = class({})

function modifier_cheater_rage:IsHidden() return false end
function modifier_cheater_rage:IsDebuff() return false end
function modifier_cheater_rage:IsPurgable() return false end
function modifier_cheater_rage:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_cheater_rage:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.bonus = ability:GetSpecialValueFor( "bonus_attack_speed" )
		self.reduction = ability:GetSpecialValueFor( "damage_reduction" )
	else
		self.bonus = self.bonus or 0
		self.reduction = self.reduction or 0
	end
end

function modifier_cheater_rage:OnRefresh()
	self:OnCreated()
end

function modifier_cheater_rage:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE,
		MODIFIER_EVENT_ON_ATTACK,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

function modifier_cheater_rage:CheckState()
	return {
		[MODIFIER_STATE_SILENCED] = true,
	}
end

function modifier_cheater_rage:GetOverrideAnimation()
	return ACT_DOTA_CAST_ABILITY_6
end

function modifier_cheater_rage:GetModifierAttackSpeedBonus_Constant()
	return self.bonus or 0
end

function modifier_cheater_rage:GetModifierDamageOutgoing_Percentage()
	return self.reduction or 0
end

function modifier_cheater_rage:OnAttack( params )
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or params.attacker ~= parent then return end
	parent:EmitSound("scar")
end