LinkLuaModifier("modifier_rostik_w_casting", "heroes/rostik/rostik_w", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ability_zuus_arc_lightning", "heroes/rostik/rostik_w", LUA_MODIFIER_MOTION_NONE)

rostik_w = class ({})

function rostik_w:Precache(context)
	PrecacheResource("soundfile", "soundevents/heroes/rostik_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/rostik_w.vpcf", context)
	PrecacheResource("particle", "particles/rostik_q_lightning.vpcf", context)
	PrecacheResource("particle", "particles/mk_ti9_immortal_army_radius_b_rostik.vpcf", context)
	PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_zuus.vsndevts", context)
end



function rostik_w:GetAOERadius()
	return self:GetSpecialValueFor("target_radius")
end

function rostik_w:OnAbilityPhaseStart()
	if not IsServer() then return true end
	self.point = self:GetCursorPosition()
	return true
end

function rostik_w:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local point = self:GetCursorPosition() or self.point or caster:GetAbsOrigin()
	self.point = point
	self.modifier = caster:AddNewModifier(caster, self, "modifier_rostik_w_casting", {
		duration = self:GetSpecialValueFor("duration"),
		x = point.x,
		y = point.y,
		z = point.z,
	})
	if not global_sounds_muted then
		EmitSoundOn("rostik_w", caster)
	end
end

modifier_rostik_w_casting = class ({})
function modifier_rostik_w_casting:IsPurgable() return false end
function modifier_rostik_w_casting:IsHidden() return true end

function modifier_rostik_w_casting:Setup(kv)
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	if not ability or ability:IsNull() or not caster or caster:IsNull() then
		self:Destroy()
		return
	end

	if self.radius_fx then
		ParticleManager:DestroyParticle(self.radius_fx, false)
		ParticleManager:ReleaseParticleIndex(self.radius_fx)
		self.radius_fx = nil
	end

	if kv and kv.x and kv.y then
		self.point = Vector(kv.x, kv.y, kv.z or 0)
	elseif ability.point then
		self.point = ability.point
	else
		self.point = caster:GetAbsOrigin()
	end

	self.caster = caster
	self.target_radius = ability:GetSpecialValueFor("target_radius")
	self.radius = ability:GetSpecialValueFor("radius")
	self.damage = ability:GetSpecialValueFor("damage")
	self.multi = ability:GetSpecialValueFor("int_multi")
	self.blasts = ability:GetSpecialValueFor("blasts")
	self.duration = ability:GetSpecialValueFor("duration")
	self.chance = ability:GetSpecialValueFor("chance")
	self.stun_duration = ability:GetSpecialValueFor("stun_duration")
	self.jump_delay = ability:GetSpecialValueFor("jump_delay")
	self.jump_count = ability:GetSpecialValueFor("jump_count")
	self.radius_jump = ability:GetSpecialValueFor("radius_jump")
	self.arc_damage_percent = ability:GetSpecialValueFor("arc_damage_percent")
	self.damage_type = ability:GetAbilityDamageType()

	if self.blasts <= 0 then self.blasts = 1 end
	if self.duration <= 0 then self.duration = 5 end
	self.interval = math.max(0.05, self.duration / self.blasts)
	self.max_offset = math.max(0, self.target_radius - self.radius)

	self.radius_fx = ParticleManager:CreateParticle("particles/mk_ti9_immortal_army_radius_b_rostik.vpcf", PATTACH_WORLDORIGIN, nil)
	ParticleManager:SetParticleControl(self.radius_fx, 0, self.point)
	local fx_r = self.target_radius + 25
	ParticleManager:SetParticleControl(self.radius_fx, 1, Vector(fx_r, fx_r, fx_r))

	self:OnIntervalThink()
	if not self:IsNull() then
		self:StartIntervalThink(self.interval)
	end
end

function modifier_rostik_w_casting:OnCreated(kv)
	if not IsServer() then return end
	self:Setup(kv)
end

function modifier_rostik_w_casting:OnRefresh(kv)
	if not IsServer() then return end
	self:Setup(kv)
end

function modifier_rostik_w_casting:OnDestroy()
	if not IsServer() then return end
	if self.radius_fx then
		ParticleManager:DestroyParticle(self.radius_fx, false)
		ParticleManager:ReleaseParticleIndex(self.radius_fx)
		self.radius_fx = nil
	end
end

function modifier_rostik_w_casting:OnIntervalThink()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	self.caster = caster

	local ability = self:GetAbility()
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	if valid_ability then
		self.target_radius = valid_ability:GetSpecialValueFor("target_radius")
		self.radius = valid_ability:GetSpecialValueFor("radius")
		self.damage = valid_ability:GetSpecialValueFor("damage")
		self.multi = valid_ability:GetSpecialValueFor("int_multi")
		self.chance = valid_ability:GetSpecialValueFor("chance")
		self.stun_duration = valid_ability:GetSpecialValueFor("stun_duration")
		self.jump_delay = valid_ability:GetSpecialValueFor("jump_delay")
		self.jump_count = valid_ability:GetSpecialValueFor("jump_count")
		self.radius_jump = valid_ability:GetSpecialValueFor("radius_jump")
		self.arc_damage_percent = valid_ability:GetSpecialValueFor("arc_damage_percent")
		self.max_offset = math.max(0, self.target_radius - self.radius)
	end

	local _x = RandomFloat(-self.max_offset, self.max_offset)
	local _y = RandomFloat(-self.max_offset, self.max_offset)
	local point = self.point + Vector(_x, _y, 0)

	local particle = ParticleManager:CreateParticle("particles/rostik_w.vpcf", PATTACH_WORLDORIGIN, caster)
	ParticleManager:SetParticleControl(particle, 0, point)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, self.radius, self.radius))
	ParticleManager:ReleaseParticleIndex(particle)

	local units = FindUnitsInRadius(caster:GetTeamNumber(), point, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false)
	local intellect = (caster.GetIntellect and caster:GetIntellect(false)) or 0
	local damage = self.damage + (intellect / 100 * self.multi)
	local chance = self.chance
	local stun_duration = self.stun_duration
	local damageTable = {
		attacker = caster,
		damage = damage,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = valid_ability,
	}

	for _, unit in pairs(units) do
		if caster:IsNull() then return end
		if unit and not unit:IsNull() and unit:IsAlive() then
			local ab = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
			damageTable.ability = ab
			damageTable.victim = unit
			if RandomInt(0, 100) <= chance then
				caster:AddNewModifier(caster, ab, "modifier_ability_zuus_arc_lightning", {
					starting_unit_entindex = unit:entindex(),
					jump_delay = self.jump_delay,
					jump_count = self.jump_count,
					radius_jump = self.radius_jump,
					arc_damage_percent = self.arc_damage_percent,
					damage_type = self.damage_type,
				})
				if not unit:IsNull() and unit:IsAlive() and not caster:IsNull() and stun_duration > 0 then
					local ab2 = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
					unit:AddNewModifier(caster, ab2, "modifier_generic_stunned_lua", {duration = stun_duration})
				end
			end
			if not unit:IsNull() and unit:IsAlive() and not caster:IsNull() then
				damageTable.ability = (valid_ability and not valid_ability:IsNull()) and valid_ability or nil
				ApplyDamage(damageTable)
			end
		end
	end

	if not caster:IsNull() then
		EmitSoundOnLocationWithCaster(point, "rostik_w_bolt", caster)
	end
end


modifier_ability_zuus_arc_lightning = class({
    IsHidden                = function(self) return true end,
    IsPurgable              = function(self) return false end,
    IsDebuff                = function(self) return false end,
    IsBuff                  = function(self) return true end,
    RemoveOnDeath           = function(self) return false end,
    GetAttributes           = function(self) return MODIFIER_ATTRIBUTE_MULTIPLE end,
})

function modifier_ability_zuus_arc_lightning:OnCreated(kv)
    if not IsServer() then return end
    local ability = self:GetAbility()
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    if valid_ability then
        self.delay = valid_ability:GetSpecialValueFor("jump_delay")
        self.jump_count = valid_ability:GetSpecialValueFor("jump_count")
        self.radius = valid_ability:GetSpecialValueFor("radius_jump")
        self.damage_percent = valid_ability:GetSpecialValueFor("arc_damage_percent")
        self.damage_type = valid_ability:GetAbilityDamageType()
    else
        self.delay = kv and kv.jump_delay or 0.25
        self.jump_count = kv and kv.jump_count or 1
        self.radius = kv and kv.radius_jump or 600
        self.damage_percent = kv and kv.arc_damage_percent or 0
        self.damage_type = (kv and kv.damage_type) or DAMAGE_TYPE_MAGICAL
    end
    if not self.delay or self.delay <= 0 then self.delay = 0.25 end
    if not self.jump_count or self.jump_count <= 0 then
        self:Destroy()
        return
    end
    self.count = 0

    local start_unit = kv and kv.starting_unit_entindex and EntIndexToHScript(kv.starting_unit_entindex)
    if start_unit and not start_unit:IsNull() and start_unit:IsAlive() then
        self.actual_unit = start_unit
        self.last_pos = start_unit:GetAbsOrigin()
    else
        self:Destroy()
        return
    end

    self.affected_units = {}
    self:CreateArcLightning(self.actual_unit)
    if self:IsNull() then return end
    if self.count >= self.jump_count then
        self:Destroy()
        return
    end
    self:StartIntervalThink(self.delay)
end

function modifier_ability_zuus_arc_lightning:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then
        self:Destroy()
        return
    end

    local search_pos = (self.actual_unit and not self.actual_unit:IsNull()) and self.actual_unit:GetAbsOrigin() or self.last_pos
    if not search_pos then
        self:Destroy()
        return
    end

    local all = FindUnitsInRadius(caster:GetTeamNumber(), search_pos, nil, self.radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE, 0, false)
    local jumped = false

    for _, unit in ipairs(all) do
        if unit and not unit:IsNull() and unit:IsAlive() and not self.affected_units[unit:entindex()] then
            unit:EmitSound("Hero_Zuus.ArcLightning.Target")
            self:CreateArcLightning(unit)
            jumped = true
            break
        end
    end
    if self:IsNull() then return end
    if not jumped or self.count >= self.jump_count then
        self:Destroy()
    end
end

function modifier_ability_zuus_arc_lightning:CreateArcLightning(target)
    if not target or target:IsNull() or not target:IsAlive() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    self.count = self.count + 1
    local OldTarget = self.actual_unit
    if self.count == 1 then
        OldTarget = caster
    end

    local target_pos = target:GetAbsOrigin()
    if OldTarget and not OldTarget:IsNull() then
        local fx = ParticleManager:CreateParticle("particles/rostik_q_lightning.vpcf", PATTACH_ABSORIGIN_FOLLOW, OldTarget)
        ParticleManager:SetParticleControlEnt(fx, 0, OldTarget, PATTACH_POINT_FOLLOW, "attach_attack1", OldTarget:GetAbsOrigin(), true)
        ParticleManager:SetParticleControlEnt(fx, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target_pos, true)
        ParticleManager:ReleaseParticleIndex(fx)
    elseif self.last_pos then
        local fx = ParticleManager:CreateParticle("particles/rostik_q_lightning.vpcf", PATTACH_WORLDORIGIN, nil)
        ParticleManager:SetParticleControl(fx, 0, self.last_pos)
        ParticleManager:SetParticleControlEnt(fx, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target_pos, true)
        ParticleManager:ReleaseParticleIndex(fx)
    end

    self.actual_unit = target
    self.last_pos = target_pos
    self.affected_units[target:entindex()] = true

    local ability = self:GetAbility()
    local valid_ability = (ability and not ability:IsNull()) and ability or nil
    self.dmg = self.damage_percent * target:GetMaxHealth() * 0.01
    ApplyDamage({
        victim = target,
        attacker = caster,
        damage = self.dmg,
        damage_type = self.damage_type or DAMAGE_TYPE_MAGICAL,
        ability = valid_ability,
    })
end