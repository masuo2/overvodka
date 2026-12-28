kolyan_w = class({})
LinkLuaModifier( "modifier_kolyan_w", "heroes/kolyan/kolyan_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kolyan_w_stack", "heroes/kolyan/kolyan_w", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kolyan_e", "heroes/kolyan/kolyan_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kolyan_e_debuff", "heroes/kolyan/kolyan_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kolyan_e_stack", "heroes/kolyan/kolyan_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_kolyan_e_abilities", "heroes/kolyan/kolyan_e", LUA_MODIFIER_MOTION_NONE )

function kolyan_w:Precache(context)
    PrecacheResource("particle", "particles/heroes/kolyan/kolyan_w_cast.vpcf", context)
    PrecacheResource("particle", "particles/heroes/kolyan/kolyan_w_debuff.vpcf", context)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_bristleback.vsndevts", context)
    PrecacheResource("soundfile", "soundevents/heroes/kolyan_sounds.vsndevts", context)
	PrecacheResource("particle", "particles/econ/items/slark/slark_ti6_blade/slark_ti6_blade_essence_shift_gold.vpcf", context)
end

function kolyan_w:GetCooldown( level )
    local base_cd = self.BaseClass.GetCooldown( self, level )
    if GetMapName() == "overvodka_5x5" then
        return base_cd + self:GetSpecialValueFor("dota_bonus_cooldown")
    end
    return base_cd
end

function kolyan_w:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    local origin = caster:GetOrigin()
    local forward = caster:GetForwardVector()
    local forward2D = Vector(forward.x, forward.y, 0)
    if forward2D:Length2D() > 0 then
        forward2D = forward2D:Normalized()
    else
        forward2D = Vector(1, 0, 0)
    end
    local radius = self:GetSpecialValueFor("radius")
    local stack_damage = self:GetSpecialValueFor("quill_stack_damage")
    local base_damage = self:GetSpecialValueFor("quill_base_damage")
    local max_damage = self:GetSpecialValueFor("max_damage")
    local stack_duration = self:GetSpecialValueFor("quill_stack_duration")
    local cone_half_angle = self:GetSpecialValueFor("angle") / 2
    local has_facet = self:GetSpecialValueFor("hasfacet") > 0
    local facet_duration = self:GetSpecialValueFor("duration")
    local enemies = FindUnitsInRadius(
        caster:GetTeamNumber(),
        origin,
        nil,
        radius,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
        FIND_ANY_ORDER,
        false
    )

    local damageTable = {
        attacker = caster,
        damage_type = DAMAGE_TYPE_PHYSICAL,
        ability = self,
    }

    for _, enemy in pairs(enemies) do
        if not caster or caster:IsNull() then break end
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            local diff = enemy:GetOrigin() - origin
            diff.z = 0
            local in_cone = false
            if diff:Length2D() <= 0.01 then
                in_cone = true
            else
                local direction = diff:Normalized()
                local angle = math.deg(math.acos(math.max(-1, math.min(1, forward2D:Dot(direction)))))
                in_cone = (angle <= cone_half_angle)
            end
            if in_cone then
                local modifier = enemy:FindModifierByNameAndCaster("modifier_kolyan_w", caster)
                local stack = (modifier and not modifier:IsNull()) and modifier:GetStackCount() or 0
                damageTable.victim = enemy
                damageTable.damage = math.min(base_damage + stack * stack_damage, max_damage)
                ApplyDamage(damageTable)
                if not caster or caster:IsNull() then break end
                if enemy and not enemy:IsNull() and enemy:IsAlive() then
                    enemy:AddNewModifier(
                        caster,
                        self,
                        "modifier_kolyan_w",
                        { stack_duration = stack_duration }
                    )
                    self:PlayEffects2(enemy)
                    if has_facet and enemy:IsRealHero() then
                        local abil = caster:FindAbilityByName("kolyan_e")
                        if abil and not abil:IsNull() and abil:GetLevel() > 0 then
                            enemy:AddNewModifier(caster, abil, "modifier_kolyan_e_debuff", { stack_duration = facet_duration })
                            self:PlayEffects(enemy)
                            local mod = caster:FindModifierByName("modifier_kolyan_e")
                            if mod and not mod:IsNull() then
                                mod:AddStack( facet_duration )
                            end
                        end
                    end
                end
            end
        end
    end
    if caster and not caster:IsNull() then
        self:PlayEffects1()
    end
end

function kolyan_w:PlayEffects( target )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() or not target or target:IsNull() then return end
	local particle_cast = "particles/econ/items/slark/slark_ti6_blade/slark_ti6_blade_essence_shift_gold.vpcf"
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, target )
	ParticleManager:SetParticleControl( effect_cast, 1, caster:GetOrigin() + Vector( 0, 0, 64 ) )
	ParticleManager:ReleaseParticleIndex( effect_cast )
end

function kolyan_w:PlayEffects1()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local particle_cast = "particles/heroes/kolyan/kolyan_w_cast.vpcf"
    local sound_cast = "kolyan_w_"..RandomInt(1,2)
	local effect_cast = ParticleManager:CreateParticle(particle_cast, PATTACH_ABSORIGIN, caster )
	ParticleManager:ReleaseParticleIndex( effect_cast )
	EmitSoundOn( sound_cast, caster )
end

function kolyan_w:PlayEffects2( target )
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local sound_cast = "Hero_Bristleback.QuillSpray.Target"
	EmitSoundOn( sound_cast, caster )
end

modifier_kolyan_w = class({})

function modifier_kolyan_w:IsHidden()
	return false
end

function modifier_kolyan_w:IsDebuff()
	return true
end

function modifier_kolyan_w:IsPurgable()
	return false
end

function modifier_kolyan_w:DestroyOnExpire()
	return false
end

function modifier_kolyan_w:UpdateValues()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		self.slow = ability:GetSpecialValueFor("slow")
		self.armor = ability:GetSpecialValueFor("armor")
	else
		self.slow = self.slow or 0
		self.armor = self.armor or 0
	end
end

function modifier_kolyan_w:AddStackModifier( stack_duration )
	local parent = self:GetParent()
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not parent or parent:IsNull() then return false end
	local dur = tonumber(stack_duration) or 0
	if dur <= 0 and ability and not ability:IsNull() then
		dur = ability:GetSpecialValueFor("quill_stack_duration")
	end
	if dur <= 0 then return false end
	local stack_mod = parent:AddNewModifier(
		caster,
		ability,
		"modifier_kolyan_w_stack",
		{
			duration = dur,
		}
	)
	if stack_mod and not stack_mod:IsNull() then
		stack_mod.parent_modifier = self
		return true
	end
	return false
end

function modifier_kolyan_w:OnCreated( kv )
	self:UpdateValues()
	if IsServer() then
		if self:AddStackModifier( kv and kv.stack_duration ) then
			self:SetStackCount( 1 )
		else
			self:Destroy()
		end
	end
end

function modifier_kolyan_w:OnRefresh( kv )
	self:UpdateValues()
	if IsServer() then
		if self:AddStackModifier( kv and kv.stack_duration ) then
			self:IncrementStackCount()
		end
	end
end

function modifier_kolyan_w:OnDestroy( kv )
end

function modifier_kolyan_w:DeclareFunctions()
    local funcs = {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
    }
    return funcs
end

function modifier_kolyan_w:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    local slow = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("slow") or (self.slow or 0)
    return self:GetStackCount() * slow
end

function modifier_kolyan_w:GetModifierPhysicalArmorBonus()
    local ability = self:GetAbility()
    local armor = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("armor") or (self.armor or 0)
    return self:GetStackCount() * armor
end

function modifier_kolyan_w:RemoveStack( kv )
	if self:GetStackCount() > 0 then
		self:DecrementStackCount()
	end
	if self:GetStackCount() < 1 then
		self:Destroy()
	end
end

function modifier_kolyan_w:GetEffectName()
	return "particles/heroes/kolyan/kolyan_w_debuff.vpcf"
end

function modifier_kolyan_w:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

modifier_kolyan_w_stack = class({})

function modifier_kolyan_w_stack:IsHidden()
	return true
end

function modifier_kolyan_w_stack:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE 
end

function modifier_kolyan_w_stack:IsPurgable()
	return false
end

function modifier_kolyan_w_stack:OnCreated( kv )
end

function modifier_kolyan_w_stack:OnRefresh( kv )
end

function modifier_kolyan_w_stack:OnDestroy( kv )
	if IsServer() then
		if self.parent_modifier and not self.parent_modifier:IsNull() then
			self.parent_modifier:RemoveStack()
		end
	end
end