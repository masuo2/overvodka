LinkLuaModifier( "modifier_bikov_w",          "heroes/bikov/bikov_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_bikov_w_fatigue",  "heroes/bikov/bikov_w", LUA_MODIFIER_MOTION_NONE )

bikov_w = class({})

function bikov_w:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/bikov_sounds.vsndevts", ctx)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_obsidian_destroyer.vsndevts", ctx)
    PrecacheResource("particle", "particles/heroes/bikov/bikov_w_prison.vpcf", ctx)
	PrecacheResource("particle", "particles/units/heroes/hero_abaddon/abaddon_curse_frostmourne_debuff.vpcf", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_obsidian_destroyer/obsidian_destroyer_prison_ring.vpcf", ctx)
end

function bikov_w:CastFilterResultTarget(t)
	if not t or t:IsNull() then return UF_FAIL_OTHER end
	local c = self:GetCaster()
	if not c or c:IsNull() then return UF_FAIL_OTHER end
	local canAllies = self:GetSpecialValueFor("both_teams") > 0
	local allies = (t:GetTeamNumber() == c:GetTeamNumber())
	if allies and not canAllies then
		self._err = "#dota_hud_error_cant_cast_on_ally"
		return UF_FAIL_CUSTOM
	end
	local team = canAllies and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY
	local nResult = UnitFilter(
		t,
		team,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE,
		c:GetTeamNumber()
	)
	if nResult ~= UF_SUCCESS then
		return nResult
	end
	return UF_SUCCESS
end

function bikov_w:GetCustomCastErrorTarget() return self._err or "" end

function bikov_w:OnSpellStart()
	if not IsServer() then return end
	local c = self:GetCaster()
	local t = self:GetCursorTarget()
	if not c or c:IsNull() or not t or t:IsNull() then return end

	local allies    = (t:GetTeamNumber() == c:GetTeamNumber())
	if (not allies) and t:TriggerSpellAbsorb(self) then return end

	local canAllies = self:GetSpecialValueFor("both_teams") > 0
	local is_ally   = (allies and canAllies) and 1 or 0

	local dur = self:GetSpecialValueFor("prison_duration")
	if not allies then
		dur = dur * (1 - t:GetStatusResistance())
	end
	dur = math.max(0.05, dur)
	t:AddNewModifier(c, self, "modifier_bikov_w", { duration = dur, is_ally = is_ally })

	if is_ally == 1 then
		self:EndCooldown()
		local base = self:GetCooldown(self:GetLevel() - 1)
		self:StartCooldown(math.max(0, base * 0.5 * c:GetCooldownReduction()))
	end
    EmitSoundOn("bikov_w_"..RandomInt(1, 3), t)
	EmitSoundOn("Hero_ObsidianDestroyer.AstralImprisonment.Cast", c)
end


modifier_bikov_w = class({})

function modifier_bikov_w:IsHidden() return false end
function modifier_bikov_w:IsDebuff()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not caster or caster:IsNull() or not parent or parent:IsNull() then
		return not self.is_ally
	end
	return caster:GetTeamNumber() ~= parent:GetTeamNumber()
end
function modifier_bikov_w:IsStunDebuff() return true end
function modifier_bikov_w:IsPurgable() return false end
function modifier_bikov_w:IsPurgeException() return false end
function modifier_bikov_w:RemoveOnDeath() return false end

function modifier_bikov_w:ApplyBanishFX()
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then return end
	ProjectileManager:ProjectileDodge(parent)
	parent:AddNoDraw()
	local p1 = ParticleManager:CreateParticle("particles/heroes/bikov/bikov_w_prison.vpcf", PATTACH_WORLDORIGIN, nil)
	ParticleManager:SetParticleControl(p1, 0, parent:GetOrigin())
	self:AddParticle(p1, false, false, -1, false, false)
	local p2 = ParticleManager:CreateParticleForTeam("particles/units/heroes/hero_obsidian_destroyer/obsidian_destroyer_prison_ring.vpcf", PATTACH_WORLDORIGIN, nil, caster:GetTeamNumber())
	ParticleManager:SetParticleControl(p2, 0, parent:GetOrigin())
	self:AddParticle(p2, false, false, -1, false, false)
	self._added = true
end

function modifier_bikov_w:OnCreated(kv)
	kv = kv or {}
	self.is_ally = (tonumber(kv.is_ally or 0) == 1)
	self._added = false
	if not IsServer() then return end

	local ability = self:GetAbility()
	local caster = self:GetCaster()
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end

	self.aoe_radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("radius") or 0
	self.fatigue_duration = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("fatigue_duration") or 0
	self.ms_slow_pct = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("fatigue_moveslow_pct") or 0
	self.as_slow = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("fatigue_attackspeed") or 0
	local dmg = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("damage") or 0

	self.damageTable = {
		attacker = caster,
		damage = dmg,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = (ability and not ability:IsNull()) and ability or nil,
	}

	if self.is_ally or (not parent:IsDebuffImmune()) then
		self:ApplyBanishFX()
	else
		self:StartIntervalThink(0.05)
	end
end

function modifier_bikov_w:OnRefresh(kv)
	if not IsServer() then return end
	kv = kv or {}
	self.is_ally = (tonumber(kv.is_ally or 0) == 1)
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.aoe_radius = ability:GetSpecialValueFor("radius")
		self.fatigue_duration = ability:GetSpecialValueFor("fatigue_duration")
		self.ms_slow_pct = ability:GetSpecialValueFor("fatigue_moveslow_pct")
		self.as_slow = ability:GetSpecialValueFor("fatigue_attackspeed")
		if self.damageTable then
			self.damageTable.damage = ability:GetSpecialValueFor("damage")
			self.damageTable.ability = ability
		end
	end
	local parent = self:GetParent()
	if (not self._added) and parent and not parent:IsNull() and (self.is_ally or not parent:IsDebuffImmune()) then
		self:ApplyBanishFX()
		self:StartIntervalThink(-1)
	end
end

function modifier_bikov_w:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local caster = self:GetCaster()
	if not parent or parent:IsNull() or not caster or caster:IsNull() then
		self:StartIntervalThink(-1)
		return
	end
	if not self._added and (self.is_ally or not parent:IsDebuffImmune()) then
		self:ApplyBanishFX()
		self:StartIntervalThink(-1)
	end
end

function modifier_bikov_w:OnDestroy()
	if not IsServer() then return end
	self:StartIntervalThink(-1)
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	if self._added then
		parent:RemoveNoDraw()
	end

	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	EmitSoundOnLocationWithCaster(parent:GetOrigin(), "Hero_ObsidianDestroyer.AstralImprisonment.End", caster)

	local enemies = {}
	local rad = self.aoe_radius or 0

	if rad > 0 then
		enemies = FindUnitsInRadius(
			caster:GetTeamNumber(), parent:GetOrigin(), nil, rad,
			DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false
		)
	else
		if not self.is_ally and parent:IsAlive() then
			enemies = { parent }
		end
	end

	if #enemies > 0 then
		local ability = self:GetAbility()
		if ability and ability:IsNull() then ability = nil end
		local fdur = ability and ability:GetSpecialValueFor("fatigue_duration") or (self.fatigue_duration or 0)
		if self.damageTable then
			self.damageTable.ability = ability
		end

		for _,v in ipairs(enemies) do
			if v and not v:IsNull() and v:IsAlive() then
				if self.damageTable then
					self.damageTable.victim = v
					ApplyDamage(self.damageTable)
				end

				if v and not v:IsNull() and v:IsAlive() and fdur > 0 then
					local applied_dur = math.max(0.05, fdur * (1 - v:GetStatusResistance()))
					v:AddNewModifier(caster, ability, "modifier_bikov_w_fatigue", {
						duration = applied_dur,
						ms_slow_pct = self.ms_slow_pct or 0,
						as_slow = self.as_slow or 0,
					})
				end
			end
		end
	end
end

function modifier_bikov_w:CheckState()
    return {
        [MODIFIER_STATE_OUT_OF_GAME]                     = true,
        [MODIFIER_STATE_INVULNERABLE]                    = true,
        [MODIFIER_STATE_STUNNED]                         = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION]               = true,
        [MODIFIER_STATE_UNTARGETABLE]                    = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP]                  = true,
        [MODIFIER_STATE_NOT_ON_MINIMAP_FOR_ENEMIES]      = true,
    }
end


modifier_bikov_w_fatigue = class({})

function modifier_bikov_w_fatigue:IsDebuff() return true end
function modifier_bikov_w_fatigue:IsPurgable() return true end

function modifier_bikov_w_fatigue:OnCreated(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.ms_slow_pct = ability:GetSpecialValueFor("fatigue_moveslow_pct") or 0
        self.as_slow     = ability:GetSpecialValueFor("fatigue_attackspeed") or 0
    elseif kv then
        self.ms_slow_pct = tonumber(kv.ms_slow_pct or 0) or 0
        self.as_slow     = tonumber(kv.as_slow or 0) or 0
    else
        self.ms_slow_pct = self.ms_slow_pct or 0
        self.as_slow     = self.as_slow or 0
    end
end

function modifier_bikov_w_fatigue:OnRefresh(kv)
    self:OnCreated(kv)
end

function modifier_bikov_w_fatigue:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
    }
end

function modifier_bikov_w_fatigue:GetModifierMoveSpeedBonus_Percentage() return -(self.ms_slow_pct or 0) end
function modifier_bikov_w_fatigue:GetModifierAttackSpeedBonus_Constant()  return -(self.as_slow or 0) end

function modifier_bikov_w_fatigue:GetEffectName()
	return "particles/units/heroes/hero_abaddon/abaddon_curse_frostmourne_debuff.vpcf"
end

function modifier_bikov_w_fatigue:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end