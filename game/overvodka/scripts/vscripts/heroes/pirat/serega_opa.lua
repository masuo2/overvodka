serega_opa = class({})

function serega_opa:Precache(context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_antimage.vsndevts", context)
	PrecacheResource("soundfile", "soundevents/heroes/pirat_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/units/heroes/hero_antimage/antimage_spellshield.vpcf", context)
	PrecacheResource("particle", "particles/units/heroes/hero_antimage/antimage_spellshield_reflect.vpcf", context)
	PrecacheResource("particle", "particles/heroes/pirat/serega_opa_buff.vpcf", context)
end


LinkLuaModifier( "modifier_serega_opa", "heroes/pirat/serega_opa", LUA_MODIFIER_MOTION_NONE )

function serega_opa:OnSpellStart()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	caster:AddNewModifier( caster, self, "modifier_serega_opa", { duration = self:GetSpecialValueFor("duration") } )
	EmitSoundOn( "serega_opa", caster )
end

modifier_serega_opa = class({})

function modifier_serega_opa:IsHidden() return false end
function modifier_serega_opa:IsPurgable() return false end

function modifier_serega_opa:CacheValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.duration = ability:GetSpecialValueFor("silence_duration")
		self.mana_cost_damage_pct = ability:GetSpecialValueFor("mana_cost_damage_pct")
		self.damage_absorb = ability:GetSpecialValueFor("damage_absorb")
	else
		self.duration = self.duration or 0
		self.mana_cost_damage_pct = self.mana_cost_damage_pct or 0
		self.damage_absorb = self.damage_absorb or 0
	end
end

function modifier_serega_opa:OnCreated()
	self:CacheValues()
end

function modifier_serega_opa:OnRefresh()
	self:CacheValues()
end

function modifier_serega_opa:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_ABSORB_SPELL,
		MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
	}
end

function modifier_serega_opa:GetModifierIncomingDamage_Percentage()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		return ability:GetSpecialValueFor("damage_absorb")
	end
	return self.damage_absorb or 0
end

function modifier_serega_opa:GetAbsorbSpell( params )
	if not IsServer() then return 0 end
	if not params or not params.ability or params.ability:IsNull() then return 0 end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or parent:IsIllusion() then return 0 end
	local enemy = params.ability:GetCaster()
	if not enemy or enemy:IsNull() or enemy == parent then return 0 end
	if enemy:GetTeamNumber() == parent:GetTeamNumber() then return 0 end
	if params.ability:GetAbilityName() == "rubick_spell_steal" then return 0 end

	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	local abilityLevel = math.max((params.ability:GetLevel() or 1) - 1, 0)
	local manaCost = params.ability:GetManaCost(abilityLevel) or 0
	local damage = manaCost * (self.mana_cost_damage_pct or 0) / 100

	if enemy:IsAlive() then
		if (self.duration or 0) > 0 then
			enemy:AddNewModifier( parent, valid_ability, "modifier_generic_silenced_lua", { duration = self.duration } )
		end
		if damage > 0 then
			ApplyDamage({
				victim = enemy,
				attacker = parent,
				damage = damage,
				damage_type = DAMAGE_TYPE_PURE,
				ability = valid_ability,
			})
		end
	end
	self:PlayEffects(true)
	return 1
end

function modifier_serega_opa:GetEffectName()
	return "particles/heroes/pirat/serega_opa_buff.vpcf"
end
function modifier_serega_opa:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_serega_opa:PlayEffects( bBlock )
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_antimage/antimage_spellshield_reflect.vpcf"
	EmitSoundOn("serega_absorb", parent)
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt(effect_cast, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetOrigin(), true)
	ParticleManager:ReleaseParticleIndex( effect_cast )
end