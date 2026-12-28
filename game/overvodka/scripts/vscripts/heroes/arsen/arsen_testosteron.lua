arsen_testosteron = class({})
LinkLuaModifier( "modifier_arsen_testosteron", "heroes/arsen/modifier_arsen_testosteron", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_testosteron_debuff", "heroes/arsen/modifier_arsen_testosteron_debuff", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_arsen_testosteron_str", "heroes/arsen/arsen_testosteron", LUA_MODIFIER_MOTION_NONE )

function arsen_testosteron:Precache( context )
	PrecacheResource("soundfile", "soundevents/heroes/arsen_sounds.vsndevts", context)
	PrecacheResource( "particle", "particles/econ/items/axe/axe_ti9_immortal/axe_ti9_call.vpcf", context )
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_axe.vsndevts", context)
	PrecacheResource("particle", "particles/status_fx/status_effect_beserkers_call.vpcf", context)
	PrecacheResource("particle", "particles/econ/items/ogre_magi/ogre_ti8_immortal_weapon/ogre_ti8_immortal_bloodlust_buff.vpcf", context)
	PrecacheResource("particle", "particles/heroes/arsen/arsen_testosteron_owner.vpcf", context)
	PrecacheResource("particle", "particles/generic_gameplay/outpost_reward.vpcf", context)
end
function arsen_testosteron:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local sound_cast = "testosteron"
	StopSoundOn( sound_cast, caster )
end
function arsen_testosteron:OnAbilityPhaseStart()
	if not IsServer() then return true end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return false end
	local sound_cast = "testosteron"
	EmitSoundOn( sound_cast, caster )
	return true
end

function arsen_testosteron:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local point = caster:GetOrigin()
	local buff_duration = self:GetSpecialValueFor("buff_duration")
	local radius = self:GetSpecialValueFor("radius")
	local duration = self:GetSpecialValueFor("duration")
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(), point, nil,
		radius, DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		0, false
	)
	local hero_count = 0
	for _, enemy in pairs(enemies) do
		if enemy and not enemy:IsNull() and enemy:IsAlive() then
			if enemy:IsHero() and not enemy:IsIllusion() then
				hero_count = hero_count + 1
			end
			local debuff_dur = duration * math.max(0, 1 - enemy:GetStatusResistance())
			if debuff_dur > 0 then
				enemy:AddNewModifier( caster, self, "modifier_arsen_testosteron_debuff", { duration = debuff_dur } )
			end
		end
	end
	if buff_duration > 0 then
		caster:AddNewModifier( caster, self, "modifier_arsen_testosteron", { duration = buff_duration } )
	end
	if #enemies > 0 then
		local sound_cast = "Hero_Axe.Berserkers_Call"
		EmitSoundOn( sound_cast, caster )
		local str_per_hero = self:GetSpecialValueFor("str_per_hero")
		local str_gain = str_per_hero * hero_count
		if str_gain > 0 and buff_duration > 0 then
			caster:AddNewModifier( caster, self, "modifier_arsen_testosteron_str", { duration = buff_duration, str_gain = str_gain } )
		end
	end
	self:PlayEffects(radius)
end

function arsen_testosteron:PlayEffects(radius)
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/econ/items/axe/axe_ti9_immortal/axe_ti9_call.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( effect_cast, 2, Vector( radius, radius, radius ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

modifier_arsen_testosteron_str = class({})
function modifier_arsen_testosteron_str:IsHidden() return true end
function modifier_arsen_testosteron_str:IsPurgable() return false end

function modifier_arsen_testosteron_str:OnCreated(kv)
	if not IsServer() then return end
	self:SetStackCount(math.floor((kv and kv.str_gain) or 0))
	local parent = self:GetParent()
	if parent and not parent:IsNull() and parent.CalculateStatBonus then
		parent:CalculateStatBonus(true)
	end
end

function modifier_arsen_testosteron_str:OnRefresh(kv)
	if not IsServer() then return end
	local new_gain = math.floor((kv and kv.str_gain) or 0)
	if new_gain > 0 then
		self:SetStackCount(new_gain)
		local parent = self:GetParent()
		if parent and not parent:IsNull() and parent.CalculateStatBonus then
			parent:CalculateStatBonus(true)
		end
	end
end

function modifier_arsen_testosteron_str:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() and parent.CalculateStatBonus then
		parent:CalculateStatBonus(true)
	end
end

function modifier_arsen_testosteron_str:DeclareFunctions()
	return { MODIFIER_PROPERTY_STATS_STRENGTH_BONUS }
end
function modifier_arsen_testosteron_str:GetModifierBonusStats_Strength()
	return self:GetStackCount()
end