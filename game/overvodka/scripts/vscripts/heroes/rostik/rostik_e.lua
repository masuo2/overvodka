LinkLuaModifier( "modifier_rostik_e", "heroes/rostik/rostik_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_rostik_e_buff", "heroes/rostik/rostik_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_rostik_e_debuff", "heroes/rostik/rostik_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_rostik_e_spirits", "heroes/rostik/rostik_e", LUA_MODIFIER_MOTION_NONE )

rostik_e = class({})

function rostik_e:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/rostik_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_stormspirit.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_wisp.vsndevts", context )
	PrecacheResource( "particle", "particles/rostik_e_ambient.vpcf", context )
	PrecacheResource( "particle", "particles/rostik_e_discharge.vpcf", context )
	PrecacheResource( "particle", "particles/rostik_e_overhead.vpcf", context )
	PrecacheResource( "particle_folder",  "particles/units/heroes/hero_wisp", context )
end

function rostik_e:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	EmitSoundOn( "rostik_e", caster )
	caster:AddNewModifier( caster, self, "modifier_rostik_e", { duration = self:GetSpecialValueFor( "buff_duration" ) } )
	if caster:HasScepter() then
		local abil = caster:FindAbilityByName( "wisp_spirits" )
		if not abil or abil:IsNull() then
			abil = caster:AddAbility( "wisp_spirits" )
			if abil and not abil:IsNull() then
				abil:SetHidden( true )
				abil:SetStolen( true )
			end
		end
		if abil and not abil:IsNull() then
			abil:SetLevel( self:GetLevel() )
			caster:CastAbilityNoTarget( abil, caster:GetPlayerOwnerID() )
			caster:AddNewModifier( caster, self, "modifier_rostik_e_spirits", { duration = self:GetSpecialValueFor( "spirits_duration" ) } )
		end
	end
end


modifier_rostik_e = class({})

function modifier_rostik_e:IsHidden() return false end
function modifier_rostik_e:IsDebuff() return false end
function modifier_rostik_e:IsStunDebuff() return false end
function modifier_rostik_e:IsPurgable() return true end
function modifier_rostik_e:GetEffectName() return "particles/rostik_e_overhead.vpcf" end
function modifier_rostik_e:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end

function modifier_rostik_e:OnCreated()
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	if not self.ability or self.ability:IsNull() then
		self.bonus_as = 0
		if IsServer() then self:Destroy() end
		return
	end
	self.radius = self.ability:GetSpecialValueFor( "overload_aoe" )
	self.bonus_as = self.ability:GetSpecialValueFor( "bonus_as" )
	local damage = self.ability:GetSpecialValueFor( "overload_damage" )
	if not IsServer() then return end
	self.duration = self.ability:GetSpecialValueFor( "duration" )
	self.damage_type = self.ability:GetAbilityDamageType()
	self.damageTable = { attacker = self.parent, damage = damage, damage_type = self.damage_type, ability = self.ability }
	if self.parent and not self.parent:IsNull() then
		self.parent:AddNewModifier( self.parent, self.ability, "modifier_rostik_e_buff", {} )
	end
end

function modifier_rostik_e:OnRefresh()
	self.parent = self:GetParent()
	self.ability = self:GetAbility()
	if not self.ability or self.ability:IsNull() then return end
	self.radius = self.ability:GetSpecialValueFor( "overload_aoe" )
	self.bonus_as = self.ability:GetSpecialValueFor( "bonus_as" )
	local damage = self.ability:GetSpecialValueFor( "overload_damage" )
	if not IsServer() then return end
	self.duration = self.ability:GetSpecialValueFor( "duration" )
	self.damage_type = self.ability:GetAbilityDamageType()
	if self.damageTable then
		self.damageTable.damage = damage
		self.damageTable.damage_type = self.damage_type
		self.damageTable.ability = self.ability
	else
		self.damageTable = { attacker = self.parent, damage = damage, damage_type = self.damage_type, ability = self.ability }
	end
end

function modifier_rostik_e:OnDestroy()
	if not IsServer() then return end
	if self.parent and not self.parent:IsNull() then
		self.parent:RemoveModifierByName( "modifier_rostik_e_buff" )
	end
end

function modifier_rostik_e:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_PROCATTACK_FEEDBACK,
	}
end

function modifier_rostik_e:GetModifierAttackSpeedBonus_Constant()
	return self.bonus_as or 0
end

function modifier_rostik_e:GetModifierProcAttack_Feedback( params )
	if not IsServer() then return end
	if not params or not params.target or params.target:IsNull() then return end
	if not self.parent or self.parent:IsNull() or params.attacker ~= self.parent then return end
	if not self.damageTable then return end

	local target = params.target
	local target_pos = target:GetAbsOrigin()
	local enemies = FindUnitsInRadius( self.parent:GetTeamNumber(), target_pos, nil, self.radius or 300, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false )

	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil

	for _, enemy in pairs(enemies) do
		if self.parent:IsNull() then break end
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			self.damageTable.victim = enemy
			self.damageTable.attacker = self.parent
			self.damageTable.ability = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
			ApplyDamage( self.damageTable )
			if enemy and not enemy:IsNull() and enemy:IsAlive() and not self.parent:IsNull() then
				local ab = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
				enemy:AddNewModifier( self.parent, ab, "modifier_rostik_e_debuff", { duration = self.duration or 0.4 } )
			end
		end
	end
	if not self:IsNull() and self:GetRemainingTime() > 0 and not self.parent:IsNull() and self.parent:IsAlive() and not self.parent:HasModifier( "modifier_rostik_e_buff" ) then
		local ab = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
		self.parent:AddNewModifier( self.parent, ab, "modifier_rostik_e_buff", {} )
	end
	self:PlayEffects( target, target_pos )
end

function modifier_rostik_e:PlayEffects( target, target_pos )
	if target and not target:IsNull() then
		local effect_cast = ParticleManager:CreateParticle( "particles/rostik_e_discharge.vpcf", PATTACH_ABSORIGIN_FOLLOW, target )
		ParticleManager:ReleaseParticleIndex( effect_cast )
		EmitSoundOn( "Hero_StormSpirit.Overload", target )
	elseif target_pos and self.parent and not self.parent:IsNull() then
		local effect_cast = ParticleManager:CreateParticle( "particles/rostik_e_discharge.vpcf", PATTACH_WORLDORIGIN, nil )
		ParticleManager:SetParticleControl( effect_cast, 0, target_pos )
		ParticleManager:ReleaseParticleIndex( effect_cast )
		EmitSoundOnLocationWithCaster( target_pos, "Hero_StormSpirit.Overload", self.parent )
	end
end


modifier_rostik_e_spirits = class({})

function modifier_rostik_e_spirits:IsHidden() return true end
function modifier_rostik_e_spirits:IsDebuff() return false end
function modifier_rostik_e_spirits:IsStunDebuff() return false end
function modifier_rostik_e_spirits:IsPurgable() return true end

function modifier_rostik_e_spirits:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:RemoveModifierByName( "modifier_wisp_spirits" )
	end
end


modifier_rostik_e_buff = class({})

function modifier_rostik_e_buff:IsHidden() return true end
function modifier_rostik_e_buff:IsDebuff() return false end
function modifier_rostik_e_buff:IsStunDebuff() return false end
function modifier_rostik_e_buff:IsPurgable() return true end

function modifier_rostik_e_buff:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local effect_cast = ParticleManager:CreateParticle( "particles/rostik_e_ambient.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent )
	ParticleManager:SetParticleControlEnt( effect_cast, 0, parent, PATTACH_POINT_FOLLOW, "attach_attack1", Vector(0,0,0), true )
	self:AddParticle( effect_cast, false, false, -1, false, false )
end


modifier_rostik_e_debuff = class({})

function modifier_rostik_e_debuff:IsHidden() return false end
function modifier_rostik_e_debuff:IsDebuff() return true end
function modifier_rostik_e_debuff:IsStunDebuff() return false end
function modifier_rostik_e_debuff:IsPurgable() return true end

function modifier_rostik_e_debuff:OnCreated()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.attack_slow = ability:GetSpecialValueFor( "overload_attack_slow" )
		self.move_slow = ability:GetSpecialValueFor( "overload_move_slow" )
	else
		self.attack_slow = -80
		self.move_slow = -80
	end
end

function modifier_rostik_e_debuff:OnRefresh()
	self:OnCreated()
end

function modifier_rostik_e_debuff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

function modifier_rostik_e_debuff:GetModifierAttackSpeedBonus_Constant()
	return self.attack_slow or 0
end

function modifier_rostik_e_debuff:GetModifierMoveSpeedBonus_Percentage()
	return self.move_slow or 0
end