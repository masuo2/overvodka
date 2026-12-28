LinkLuaModifier( "modifier_chara_e", "heroes/chara/chara_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_chara_e_debuff", "heroes/chara/chara_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_chara_e_effect_webm", "heroes/chara/chara_e", LUA_MODIFIER_MOTION_NONE )
chara_e = class({})

function chara_e:Precache( ctx )
    PrecacheResource("soundfile", "soundevents/heroes/chara_sounds.vsndevts", ctx )
    PrecacheResource("particle", "particles/common/debuffs/fear/fear_debuff.vpcf", ctx )
    PrecacheResource("particle", "particles/status_fx/status_effect_doom.vpcf", ctx )
end

function chara_e:OnSpellStart()
    if not IsServer() then return end
    local caster   = self:GetCaster()
    local target   = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
    local duration = self:GetSpecialValueFor("duration")
    if target:TriggerSpellAbsorb(self) then return end
    EmitSoundOnLocationWithCaster(target:GetAbsOrigin(), "chara_e", caster)

    caster:AddNewModifier(caster, self, "modifier_chara_e", {
        target   = target:entindex(),
        duration = duration
    })

    target:AddNewModifier(caster, self, "modifier_chara_e_debuff", {
        duration   = duration * (1 - target:GetStatusResistance()),
        caster_e   = caster:entindex(),
        interval   = self:GetSpecialValueFor("interval"),
        fear_only  = 0,
    })

    if not target:IsDebuffImmune() then
        target:AddNewModifier(caster, self, "modifier_chara_e_effect_webm", {duration = duration})
    end
end


modifier_chara_e = class({})

function modifier_chara_e:IsPurgable() return false end

function modifier_chara_e:OnCreated(params)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.ms_bonus = ability:GetSpecialValueFor("ms_bonus")
        self.after_duration = ability:GetSpecialValueFor("after_duration")
    end
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    self.target = params and params.target and EntIndexToHScript(params.target) or nil
    if not self.target or self.target:IsNull() or not self.target:IsAlive() then
        self:Destroy()
        return
    end
    local order =
    {
        UnitIndex = parent:entindex(),
        OrderType = DOTA_UNIT_ORDER_ATTACK_MOVE,
        TargetIndex = self.target:entindex()
    }
    ExecuteOrderFromTable(order)
    parent:SetForceAttackTarget(self.target)
    parent:MoveToTargetToAttack(self.target)
    self:StartIntervalThink(0.1)
end

function modifier_chara_e:OnRefresh(params)
    self:OnCreated(params)
end

function modifier_chara_e:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end

    if parent:IsAlive() then
        parent:Interrupt()
    end
    parent:SetForceAttackTarget(nil)
    parent:SetForceAttackTargetAlly(nil)

    local ability = self:GetAbility()
    local after = (ability and not ability:IsNull() and ability:GetSpecialValueFor("after_duration")) or self.after_duration or 0.5

    if self.target and not self.target:IsNull() and self.target:IsAlive() then
        if after > 0 and ability and not ability:IsNull() then
            self.target:AddNewModifier(parent, ability, "modifier_chara_e_debuff", {
                duration  = after * (1 - self.target:GetStatusResistance()),
                caster_e  = parent:entindex(),
                fear_only = 1,
            })
        end
        if parent:IsAlive() then
            parent:MoveToTargetToAttack(self.target)
        end
    elseif parent:IsAlive() then
        parent:Stop()
    end
end

function modifier_chara_e:OnIntervalThink()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then
        self:Destroy()
        return
    end
    if not self.target or self.target:IsNull() or not self.target:IsAlive() or ( self.target:IsInvisible() and not parent:CanEntityBeSeenByMyTeam(self.target) ) then
        if not self:IsNull() then
            self:Destroy()
            return
        end
    else
        AddFOWViewer(parent:GetTeamNumber(), self.target:GetAbsOrigin(), 100, 0.15, true)
        parent:MoveToTargetToAttack(self.target)
    end
end

function modifier_chara_e:CheckState()
    return
    {
        [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
        [MODIFIER_STATE_UNSLOWABLE] = true,
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_CANNOT_MISS] = true,
    }
end

function modifier_chara_e:DeclareFunctions()
    return
    {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_EVENT_ON_ATTACK,
    }
end

function modifier_chara_e:OnAttack(params)
    if not IsServer() then return end
    if params and params.attacker == self:GetParent() and params.target == self.target then
        self:Destroy()
    end
end

function modifier_chara_e:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("ms_bonus")
    end
    return self.ms_bonus or 0
end

modifier_chara_e_debuff = class({})

function modifier_chara_e_debuff:IsHidden() return false end
function modifier_chara_e_debuff:IsPurgable() return true end
function modifier_chara_e_debuff:IsDebuff() return true end

function modifier_chara_e_debuff:OnCreated(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.fear_slow_pct = ability:GetSpecialValueFor("fear_slow_pct")
    end
    if not IsServer() then return end

    self.ability   = ability
    self.parent    = self:GetParent()
    self.caster    = (kv and kv.caster_e and EntIndexToHScript(tonumber(kv.caster_e))) or self:GetCaster()

    local dps      = (self.ability and not self.ability:IsNull() and self.ability:GetSpecialValueFor("damage")) or 0
    self.interval  = tonumber(kv and kv.interval or 0.25) or 0.25
    if self.interval <= 0 then self.interval = 0.25 end
    self.fear_only = tonumber(kv and kv.fear_only or 0) == 1

    self.tick_damage = (self.fear_only and 0) or (dps * self.interval)

    self._nextDamageTime = GameRules:GetGameTime() + self.interval

    self:StartIntervalThink(0.125)
end

function modifier_chara_e_debuff:OnRefresh(kv)
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.fear_slow_pct = ability:GetSpecialValueFor("fear_slow_pct")
    end
    if not IsServer() then return end

    self.ability   = ability
    self.parent    = self:GetParent()
    self.caster    = (kv and kv.caster_e and EntIndexToHScript(tonumber(kv.caster_e))) or self:GetCaster()

    local dps      = (self.ability and not self.ability:IsNull() and self.ability:GetSpecialValueFor("damage")) or 0
    if kv and kv.interval then
        self.interval = tonumber(kv.interval) or self.interval or 0.25
    end
    if not self.interval or self.interval <= 0 then self.interval = 0.25 end
    self.fear_only = tonumber(kv and kv.fear_only or 0) == 1
    self.tick_damage = (self.fear_only and 0) or (dps * self.interval)
    if not self.fear_only then
        self._nextDamageTime = GameRules:GetGameTime() + self.interval
    end
end

function modifier_chara_e_debuff:OnIntervalThink()
    if not IsServer() then return end
    if not self.parent or self.parent:IsNull() or not self.parent:IsAlive() then
        self:Destroy()
        return
    end
    if self.caster and not self.caster:IsNull() and self.caster:IsAlive() then
        local ppos = self.parent:GetAbsOrigin()
        local cpos = self.caster:GetAbsOrigin()

        local dir = (ppos - cpos)
        dir.z = 0
        local len = dir:Length2D()
        if len < 1 then
            dir = self.parent:GetForwardVector()
            dir.z = 0
            local flen = dir:Length2D()
            if flen < 0.001 then
                dir = Vector(1, 0, 0)
            else
                dir = dir / flen
            end
        else
            dir = dir / len
        end

        local dest = ppos + dir * 450
        if not self.parent:IsDebuffImmune() then
            self.parent:MoveToPosition(dest)
        end
    end

    if not self.fear_only and GameRules:GetGameTime() >= self._nextDamageTime then
        self._nextDamageTime = self._nextDamageTime + self.interval

        local attacker = self.caster
        if not attacker or attacker:IsNull() then
            attacker = self:GetCaster()
        end
        if self.parent:IsAlive() and attacker and not attacker:IsNull() and self.ability and not self.ability:IsNull() then
            ApplyDamage({
                victim      = self.parent,
                attacker    = attacker,
                damage      = self.tick_damage,
                damage_type = DAMAGE_TYPE_PURE,
                ability     = self.ability,
            })
        end
    end
end

function modifier_chara_e_debuff:CheckState()
    return {
        [MODIFIER_STATE_FEARED]             = true,
        [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
        [MODIFIER_STATE_NO_UNIT_COLLISION]  = true,
    }
end

function modifier_chara_e_debuff:DeclareFunctions()
    return {
        MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
    }
end

function modifier_chara_e_debuff:GetModifierMoveSpeedBonus_Percentage()
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        return ability:GetSpecialValueFor("fear_slow_pct")
    end
    return self.fear_slow_pct or 0
end

function modifier_chara_e_debuff:GetStatusEffectName()
	return "particles/status_fx/status_effect_doom.vpcf"
end

function modifier_chara_e_debuff:StatusEffectPriority()
	return MODIFIER_PRIORITY_SUPER_ULTRA
end

function modifier_chara_e_debuff:GetEffectName()
	return "particles/common/debuffs/fear/fear_debuff.vpcf"
end

function modifier_chara_e_debuff:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end


modifier_chara_e_effect_webm = class({})

function modifier_chara_e_effect_webm:IsPurgable() return false end
function modifier_chara_e_effect_webm:IsHidden() return true end

function modifier_chara_e_effect_webm:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local playerID = parent:GetPlayerOwnerID()
    self.playerID = playerID
    if playerID ~= nil and playerID ~= -1 then
        local player = PlayerResource:GetPlayer(playerID)
        if player then
            CustomGameEventManager:Send_ServerToPlayer(player, "CharaScreamerTrue", {})
        end
    end
end

function modifier_chara_e_effect_webm:OnDestroy()
    if not IsServer() then return end
    local playerID = self.playerID
    if playerID == nil then
        local parent = self:GetParent()
        if parent and not parent:IsNull() then
            playerID = parent:GetPlayerOwnerID()
        end
    end
    if playerID ~= nil and playerID ~= -1 then
        local player = PlayerResource:GetPlayer(playerID)
        if player then
            CustomGameEventManager:Send_ServerToPlayer(player, "CharaScreamerFalse", {})
        end
    end
end