LinkLuaModifier( "modifier_serega_blink", "heroes/pirat/serega_blink", LUA_MODIFIER_MOTION_NONE )

serega_blink = class({})

function serega_blink:GetCastRange(vLocation, hTarget)
	if IsClient() then
		return self:GetSpecialValueFor("blink_range")
	end
end

function serega_blink:Precache(context)
	PrecacheResource( "soundfile", "soundevents/heroes/pirat_sounds.vsndevts", context )
	PrecacheResource( "particle", "particles/econ/items/antimage/antimage_ti7_golden/antimage_blink_start_ti7_golden.vpcf", context )
	PrecacheResource( "particle", "particles/econ/items/antimage/antimage_ti7_golden/antimage_blink_ti7_golden_end.vpcf", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_antimage/antimage_manabreak_slow.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/pirat/serega_blink_impact.vpcf", context )
end

function serega_blink:OnSpellStart()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition()
	local origin = caster:GetOrigin()
	local max_range = self:GetSpecialValueFor("blink_range")
	local direction = point - origin
	direction.z = 0
	ProjectileManager:ProjectileDodge(caster)
	if direction:Length2D() > max_range then
		direction = direction:Normalized() * max_range
	end
	FindClearSpaceForUnit( caster, origin + direction, true )
	self:PlayEffects( origin, direction )
	caster:AddNewModifier( caster, self, "modifier_serega_blink", { duration = 4 } )
end

function serega_blink:PlayEffects( origin, direction )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local forward = Vector( direction.x, direction.y, 0 )
	if forward:Length2D() < 0.01 then
		forward = caster:GetForwardVector()
		forward.z = 0
	end
	if forward:Length2D() < 0.01 then
		forward = Vector( 1, 0, 0 )
	else
		forward = forward:Normalized()
	end
	local particle_cast_a = "particles/econ/items/antimage/antimage_ti7_golden/antimage_blink_start_ti7_golden.vpcf"
	local particle_cast_b = "particles/econ/items/antimage/antimage_ti7_golden/antimage_blink_ti7_golden_end.vpcf"
	local sound_cast_b = "serega_blink"
	local effect_cast_a = ParticleManager:CreateParticle( particle_cast_a, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( effect_cast_a, 0, origin )
	ParticleManager:SetParticleControlForward( effect_cast_a, 0, forward )
	ParticleManager:ReleaseParticleIndex( effect_cast_a )
	local effect_cast_b = ParticleManager:CreateParticle( particle_cast_b, PATTACH_ABSORIGIN, caster )
	ParticleManager:SetParticleControl( effect_cast_b, 0, caster:GetOrigin() )
	ParticleManager:SetParticleControlForward( effect_cast_b, 0, forward )
	ParticleManager:ReleaseParticleIndex( effect_cast_b )
	EmitSoundOnLocationWithCaster( caster:GetOrigin(), sound_cast_b, caster )
end

modifier_serega_blink = class({})

function modifier_serega_blink:IsPurgable() return false end
function modifier_serega_blink:IsHidden() return true end

function modifier_serega_blink:CacheValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.duration = ability:GetSpecialValueFor( "illusion_duration" )
		self.outgoing = ability:GetSpecialValueFor( "illusion_outgoing_damage" )
		self.incoming = ability:GetSpecialValueFor( "illusion_incoming_damage" )
		self.radius = ability:GetSpecialValueFor( "radius" )
		self.mana_burn = ability:GetSpecialValueFor( "mana_burn" )
		self.mana_damage_pct = ability:GetSpecialValueFor( "mana_void_damage_per_mana" )
	else
		self.duration = self.duration or 4
		self.outgoing = self.outgoing or -80
		self.incoming = self.incoming or 250
		self.radius = self.radius or 500
		self.mana_burn = self.mana_burn or 0
		self.mana_damage_pct = self.mana_damage_pct or 0
	end
	self.distance = 72
end

function modifier_serega_blink:OnCreated()
	if not IsServer() then return end
	self:CacheValues()
	self.k = 0
	self:StartIntervalThink( 1.1 )
	self:OnIntervalThink()
end

function modifier_serega_blink:OnRefresh()
	if not IsServer() then return end
	self:CacheValues()
	self.k = 0
	self:StartIntervalThink( 1.1 )
	self:OnIntervalThink()
end

function modifier_serega_blink:OnIntervalThink()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not caster:IsAlive() then
		self:StartIntervalThink( -1 )
		self:Destroy()
		return
	end
	self:CacheValues()
	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil

	if self.k == 1 then
		OvervodkaCreateIllusions(
			caster,
			caster,
			{
				outgoing_damage = self.outgoing,
				incoming_damage = self.incoming,
				duration = self.duration,
			},
			2,
			self.distance,
			false,
			true
		)
	elseif self.k == 2 then
		local enemies = FindUnitsInRadius(
			caster:GetTeamNumber(),
			caster:GetOrigin(),
			nil,
			self.radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO,
			0,
			0,
			false
		)
		for _, enemy in ipairs(enemies) do
			if enemy and not enemy:IsNull() and enemy:IsAlive() then
				local mana_pct = enemy:GetMaxMana() * self.mana_burn * 0.01
				if mana_pct > 0 then
					enemy:Script_ReduceMana( mana_pct, valid_ability )
				end
				self:PlayEffects(enemy)
			end
		end
	elseif self.k == 3 then
		local enemies = FindUnitsInRadius(
			caster:GetTeamNumber(),
			caster:GetOrigin(),
			nil,
			self.radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_HERO,
			0,
			FIND_CLOSEST,
			false
		)
		for _, enemy in ipairs(enemies) do
			if enemy and not enemy:IsNull() and enemy:IsAlive() then
				local mana_damage = (enemy:GetMaxMana() - enemy:GetMana()) * self.mana_damage_pct
				self:PlayEffectsNew(enemy)
				ApplyDamage({
					victim = enemy,
					attacker = caster,
					damage = mana_damage,
					damage_type = DAMAGE_TYPE_MAGICAL,
					ability = valid_ability,
				})
				break
			end
		end
		self:StartIntervalThink( -1 )
	end
	self.k = self.k + 1
end

function modifier_serega_blink:PlayEffects(target)
	if not target or target:IsNull() then return end
	local particle_cast = "particles/units/heroes/hero_antimage/antimage_manabreak_slow.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function modifier_serega_blink:PlayEffectsNew(target)
	if not target or target:IsNull() then return end
	local particle_cast = "particles/heroes/pirat/serega_blink_impact.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, Vector( 500, 0, 0 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end