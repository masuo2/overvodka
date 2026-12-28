flash_e = class({})
LinkLuaModifier( "modifier_flash_e", "heroes/flash/flash_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_flash_e_debuff", "heroes/flash/flash_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_flash_e_stack", "heroes/flash/flash_e", LUA_MODIFIER_MOTION_NONE )

function flash_e:GetAbilityTextureName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and caster:HasModifier("modifier_overvodka_store_skin_6") then
        return "flash_e_immortal"
    end
    return "flash_e"
end

function flash_e:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/flash_sounds.vsndevts", context)
    PrecacheResource("particle", "particles/flash_e_gain.vpcf", context)
    PrecacheResource("particle", "particles/flash_e_gain_immortal.vpcf", context)
    PrecacheResource("particle", "particles/flash_e_caster.vpcf", context)
    PrecacheResource("particle", "particles/flash_e_caster_immortal.vpcf", context)
    PrecacheResource("particle", "particles/flash_e_target.vpcf", context)
    PrecacheResource("particle", "particles/flash_e_target_immortal.vpcf", context)
end

function flash_e:CastFilterResult()
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then
        return UF_FAIL_CUSTOM
    end
    local modifier = caster:FindModifierByName("modifier_flash_e")
    if not modifier or modifier:IsNull() or modifier:GetStackCount() == 0 then
        return UF_FAIL_CUSTOM
    end
    return UF_SUCCESS
end

function flash_e:GetCustomCastError()
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then
        return "#flash_e_no_stacks"
    end
    local modifier = caster:FindModifierByName("modifier_flash_e")
    if not modifier or modifier:IsNull() or modifier:GetStackCount() == 0 then
        return "#flash_e_no_stacks"
    end
end

function flash_e:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local mod = caster:FindModifierByName("modifier_flash_e")
    if not mod or mod:IsNull() then return end

    local total_stolen = mod:GetStackCount() * self:GetSpecialValueFor("agi_gain")
    if total_stolen <= 0 then return end
    local dmg_mul = self:GetSpecialValueFor("agi_damage")
    local heal = self:GetSpecialValueFor("agi_heal") * total_stolen
    local has_skin = caster:HasModifier("modifier_overvodka_store_skin_6")

    EmitSoundOn("flash_e", caster)
    if has_skin then
        EmitSoundOn("flash_e_immortal", caster)
    end
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        caster:GetAbsOrigin(),
        nil,
        99999,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO,
        0,
        0,
        false
    )
    local name = has_skin and "particles/flash_e_target_immortal.vpcf" or "particles/flash_e_target.vpcf"
    local damage_table = {
        attacker = caster,
        damage_type = DAMAGE_TYPE_MAGICAL,
        ability = self,
    }
    for _, enemy in pairs(enemies) do
        if enemy and not enemy:IsNull() and not enemy:IsIllusion() then
            local debuff = enemy:FindModifierByName("modifier_flash_e_debuff")
            if debuff and not debuff:IsNull() then
                local debuff_stacks = debuff:GetStackCount()
                local p = ParticleManager:CreateParticle(name, PATTACH_ABSORIGIN_FOLLOW, enemy)
                ParticleManager:SetParticleControlEnt( p, 0, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
                ParticleManager:SetParticleControlEnt( p, 1, enemy, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
                ParticleManager:ReleaseParticleIndex(p)
                damage_table.victim = enemy
                damage_table.damage = dmg_mul * debuff_stacks
                ApplyDamage(damage_table)
                if enemy and not enemy:IsNull() then
                    local enemy_stacks = enemy:FindAllModifiersByName("modifier_flash_e_stack")
                    for _, stack in ipairs(enemy_stacks) do
                        if stack and not stack:IsNull() and stack.modifier == debuff then
                            stack.modifier = nil
                            stack:Destroy()
                        end
                    end
                    if debuff and not debuff:IsNull() then
                        debuff:Destroy()
                    end
                end
            end
        end
    end
    if not caster or caster:IsNull() then return end
    if caster:IsAlive() and heal > 0 then
        caster:HealWithParams(heal, self, false, true, caster, false)
        SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, caster, heal, caster:GetPlayerOwner())
    end
    local name1 = has_skin and "particles/flash_e_caster_immortal.vpcf" or "particles/flash_e_caster.vpcf"
    local p = ParticleManager:CreateParticle(name1, PATTACH_ABSORIGIN_FOLLOW, caster)
    ParticleManager:SetParticleControlEnt( p, 0, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", Vector(0,0,0), true )
    ParticleManager:ReleaseParticleIndex(p)
    local stacks = caster:FindAllModifiersByName("modifier_flash_e_stack")
    for _, stack in ipairs(stacks) do
        if stack and not stack:IsNull() and stack.modifier == mod then
            stack.modifier = nil
            stack:Destroy()
        end
    end
    if mod and not mod:IsNull() then
        mod:SetStackCount(0)
    end
end

function flash_e:GetIntrinsicModifierName()
	return "modifier_flash_e"
end

modifier_flash_e = class({})

function modifier_flash_e:IsHidden() return (self:GetStackCount() == 0) end
function modifier_flash_e:IsDebuff() return false end
function modifier_flash_e:IsPurgable() return false end

function modifier_flash_e:OnCreated( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.agi_gain = ability:GetSpecialValueFor( "agi_gain" )
		self.duration = ability:GetSpecialValueFor( "duration" )
		self.base_interval = math.max(ability:GetSpecialValueFor( "interval" ), 0.1)
		self.radius = ability:GetSpecialValueFor( "radius" )
	else
		self.agi_gain = 1
		self.duration = 12.5
		self.base_interval = 1.8
		self.radius = 0
	end
	if IsServer() then
		local parent = self:GetParent()
		if parent and not parent:IsNull() and not parent:IsIllusion() then
			self:StartIntervalThink(self.base_interval)
		end
	end
end

function modifier_flash_e:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.agi_gain = ability:GetSpecialValueFor( "agi_gain" )
		self.duration = ability:GetSpecialValueFor( "duration" )
		self.base_interval = math.max(ability:GetSpecialValueFor( "interval" ), 0.1)
		self.radius = ability:GetSpecialValueFor( "radius" )
	end
end

function modifier_flash_e:OnDestroy()
	if IsServer() then
		self:StartIntervalThink(-1)
	end
end

function modifier_flash_e:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
	}
	return funcs
end

function modifier_flash_e:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() or parent:IsIllusion() or not ability or ability:IsNull() then
		self:StartIntervalThink(-1)
		return
	end
	self.agi_gain = ability:GetSpecialValueFor( "agi_gain" )
	self.duration = ability:GetSpecialValueFor( "duration" )
	self.base_interval = math.max(ability:GetSpecialValueFor( "interval" ), 0.1)
	self.radius = ability:GetSpecialValueFor( "radius" )

    if ability:GetLevel() <= 0 or self.radius <= 0 or not parent:IsAlive() or parent:PassivesDisabled() then
        self:StartIntervalThink(self.base_interval)
        return
    end
    local current_speed = parent:GetMoveSpeedModifier(parent:GetBaseMoveSpeed(), true)
    if current_speed > 1 and parent:IsMoving() then
        local enemies = FindUnitsInRadius(
            parent:GetTeamNumber(),
            parent:GetAbsOrigin(),
            nil,
            self.radius,
            DOTA_UNIT_TARGET_TEAM_ENEMY,
            DOTA_UNIT_TARGET_HERO,
            0,
            0,
            false
        )
        for _, enemy in pairs(enemies) do
            if enemy and not enemy:IsNull() and enemy:IsAlive() and not enemy:IsIllusion() then
                local debuff = enemy:AddNewModifier(
                    parent,
                    ability,
                    "modifier_flash_e_debuff",
                    {
                        stack_duration = self.duration,
                    }
                )
                if debuff and not debuff:IsNull() then
                    self:AddStack( self.duration )
                    self:PlayEffects( enemy )
                end
            end
        end
    end
    local next_interval = self.base_interval
    if current_speed > 1 then
        next_interval = self.base_interval / (current_speed / 300)
        next_interval = math.max(next_interval, 0.2)
    end
    self:StartIntervalThink(next_interval)
end

function modifier_flash_e:GetModifierBonusStats_Agility()
	return self:GetStackCount() * (self.agi_gain or 0)
end

function modifier_flash_e:AddStack( duration )
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() then return end
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	local mod = parent:AddNewModifier(
		parent,
		valid_ability,
		"modifier_flash_e_stack",
		{
			duration = duration or self.duration,
		}
	)
	if mod and not mod:IsNull() then
		mod.modifier = self
		self:IncrementStackCount()
	end
end

function modifier_flash_e:RemoveStack()
    if self and not self:IsNull() and self:GetStackCount() > 0 then
	    self:DecrementStackCount()
    end
end

function modifier_flash_e:PlayEffects( target )
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not target or target:IsNull() then return end
    local name = "particles/flash_e_gain.vpcf"
    if parent:HasModifier("modifier_overvodka_store_skin_6") then
        name = "particles/flash_e_gain_immortal.vpcf"
    end
	local effect_cast = ParticleManager:CreateParticle( name, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, parent:GetAbsOrigin() + Vector( 0, 0, 64 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

modifier_flash_e_debuff = class({})

function modifier_flash_e_debuff:IsHidden() return false end
function modifier_flash_e_debuff:IsDebuff() return true end
function modifier_flash_e_debuff:IsPurgable() return false end

function modifier_flash_e_debuff:OnCreated( kv )
	local ability = self:GetAbility()
	self.stat_loss = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "stat_loss" ) or 1
	self.duration = (kv and kv.stack_duration) or ((ability and not ability:IsNull()) and ability:GetSpecialValueFor( "duration" )) or 12.5
	if IsServer() then
		self:AddStack( self.duration )
	end
end

function modifier_flash_e_debuff:OnRefresh( kv )
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.stat_loss = ability:GetSpecialValueFor( "stat_loss" )
	end
	if kv and kv.stack_duration then
		self.duration = kv.stack_duration
	end

	if IsServer() then
		self:AddStack( self.duration )
	end
end

function modifier_flash_e_debuff:OnDestroy( kv )
end

function modifier_flash_e_debuff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
	}
	return funcs
end

function modifier_flash_e_debuff:GetModifierBonusStats_Agility()
	return self:GetStackCount() * -(self.stat_loss or 0)
end


function modifier_flash_e_debuff:AddStack( duration )
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() then return end
	local valid_ability = (ability and not ability:IsNull()) and ability or nil
	local mod = parent:AddNewModifier(
		parent,
		valid_ability,
		"modifier_flash_e_stack",
		{
			duration = duration or self.duration,
		}
	)
	if mod and not mod:IsNull() then
		mod.modifier = self
		self:IncrementStackCount()
	end
end

function modifier_flash_e_debuff:RemoveStack()
    if self and not self:IsNull() then
        if self:GetStackCount() > 0 then
            self:DecrementStackCount()
        end
        if self:GetStackCount() <= 0 then
            self:Destroy()
        end
    end
end

modifier_flash_e_stack = class({})

function modifier_flash_e_stack:IsHidden() return true end
function modifier_flash_e_stack:IsPurgable() return false end
function modifier_flash_e_stack:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end
function modifier_flash_e_stack:OnCreated( kv )
end

function modifier_flash_e_stack:OnRemoved()
    if IsServer() then
        if self.modifier and not self.modifier:IsNull() then
            self.modifier:RemoveStack()
        end
    end
end