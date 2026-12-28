modifier_overvodka_store_skin_15 = class({
	IsHidden = function(self) return true end,
	IsPurgable = function(self) return false end,
	IsPurgeException = function(self) return false end,
	IsDebuff = function(self) return false end,
	RemoveOnDeath = function(self) return false end,
	IsPermanent = function(self) return true end,
	AllowIllusionDuplicate = function(self) return true end,
	GetAttributes = function(self) return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE + MODIFIER_ATTRIBUTE_PERMANENT end,
})

function modifier_overvodka_store_skin_15:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_PROJECTILE_NAME,
		MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND,
		MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS,
	}
end

function modifier_overvodka_store_skin_15:GetActivityTranslationModifiers()
	return "error_sans"
end

function modifier_overvodka_store_skin_15:GetModifierProjectileName()
	return "particles/error_sans/sans_base_attack.vpcf"
end

function modifier_overvodka_store_skin_15:GetAttackSound()
	return "ErrorSans.Attack"
end

function modifier_overvodka_store_skin_15:GetModifierModelChange()
	return "models/sans/error/error_sans.vmdl"
end

function modifier_overvodka_store_skin_15:GetEffectName()
	return "particles/error_sans/error_idle.vpcf"
end

function modifier_overvodka_store_skin_15:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
