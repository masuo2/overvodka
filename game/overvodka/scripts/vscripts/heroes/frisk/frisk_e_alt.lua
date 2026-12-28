LinkLuaModifier("modifier_frisk_e_alt_slow", "heroes/frisk/frisk_e_alt", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier("modifier_frisk_e_alt_buff", "heroes/frisk/frisk_e_alt", LUA_MODIFIER_MOTION_NONE )

frisk_e_alt = class({})

function frisk_e_alt:Precache(context)
    PrecacheResource("particle", "particles/heroes/frisk/frisk_e_alt_buff.vpcf", context)
    PrecacheResource("particle", "particles/heroes/frisk/frisk_e_alt_projectile.vpcf", context)
    PrecacheResource("particle", "particles/heroes/frisk/frisk_e_alt_slow.vpcf", context)
    PrecacheResource("soundfile", "soundevents/heroes/frisk_sounds.vsndevts", context)
end

function frisk_e_alt:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
	local target = self:GetCursorTarget()
    if not caster or caster:IsNull() or not target or target:IsNull() then return end
    EmitSoundOn("frisk_dog_start", caster)
	local projectile_speed = self:GetSpecialValueFor("blast_speed")
	local projectile_name = "particles/heroes/frisk/frisk_e_alt_projectile.vpcf"
	
	local info = {
		EffectName = projectile_name,
		Ability = self,
		iMoveSpeed = projectile_speed,
		Source = caster,
		Target = target,
		iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_ATTACK_2
	}
	ProjectileManager:CreateTrackingProjectile( info )
end

function frisk_e_alt:OnProjectileHit( hTarget, vLocation )
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return true end
	if hTarget and not hTarget:IsNull() and hTarget:IsAlive() and ( not hTarget:IsInvulnerable() ) and ( not hTarget:IsMagicImmune() ) and ( not hTarget:TriggerSpellAbsorb( self ) ) then
		local dot_duration = self:GetSpecialValueFor( "blast_dot_duration" )
		hTarget:AddNewModifier( caster, self, "modifier_frisk_e_alt_slow", { duration = dot_duration * (1 - hTarget:GetStatusResistance()) } )
        EmitSoundOn( "klonk", hTarget )
        EmitSoundOn( "frisk_dog_hit", hTarget )
	end
	return true
end


modifier_frisk_e_alt_slow = class({})

function modifier_frisk_e_alt_slow:IsHidden() return false end
function modifier_frisk_e_alt_slow:IsPurgable() return true end

function modifier_frisk_e_alt_slow:OnCreated( kv )
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.dot_damage = ability:GetSpecialValueFor( "damage" )
        self.dot_slow = ability:GetSpecialValueFor( "blast_slow" )
        self.interval = ability:GetSpecialValueFor( "interval" )
        self.bonus_as = ability:GetSpecialValueFor( "bonus_attack_speed" )
        self.as_duration = ability:GetSpecialValueFor( "as_duration" )
    else
        self.dot_damage = 0
        self.dot_slow = 0
        self.interval = 0.4
        self.bonus_as = 0
        self.as_duration = 1.0
    end
    if not self.interval or self.interval <= 0 then
        self.interval = 0.4
    end
    if not IsServer() then return end
	self.duration = kv and kv.duration or 0
	self:StartIntervalThink( self.interval )
    self:OnIntervalThink()
end

function modifier_frisk_e_alt_slow:OnRefresh( kv )
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.dot_damage = ability:GetSpecialValueFor( "damage" )
        self.dot_slow = ability:GetSpecialValueFor( "blast_slow" )
        self.interval = ability:GetSpecialValueFor( "interval" )
        self.bonus_as = ability:GetSpecialValueFor( "bonus_attack_speed" )
        self.as_duration = ability:GetSpecialValueFor( "as_duration" )
    end
    if not self.interval or self.interval <= 0 then
        self.interval = 0.4
    end
    if not IsServer() then return end
    self.duration = kv and kv.duration or self.duration
end

function modifier_frisk_e_alt_slow:DeclareFunctions()	
	local funcs = {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
        MODIFIER_EVENT_ON_ATTACK_START,
	}
	return funcs
end

function modifier_frisk_e_alt_slow:GetModifierMoveSpeedBonus_Percentage( params )
	return self.dot_slow or 0
end

function modifier_frisk_e_alt_slow:OnAttackStart( params )
	if IsServer() then
        local parent = self:GetParent()
        local caster = self:GetCaster()
        if not parent or parent:IsNull() or not caster or caster:IsNull() then return end
        if not params or not params.attacker or params.attacker:IsNull() then return end
		if params.target ~= parent then return end
        if params.attacker:GetTeamNumber() ~= caster:GetTeamNumber() then return end
		if params.attacker:IsBuilding() then return end
        local ability = self:GetAbility()
        if ability and ability:IsNull() then ability = nil end
		params.attacker:AddNewModifier(
			parent, 
			ability,
			"modifier_frisk_e_alt_buff",
			{
                as = self.bonus_as or 0,
                as_dur = self.as_duration or 1.0,
            }
		)
	end
end

function modifier_frisk_e_alt_slow:OnIntervalThink()
	if IsServer() then
        local parent = self:GetParent()
        local caster = self:GetCaster()
        if not parent or parent:IsNull() or not parent:IsAlive() then return end
        if not caster or caster:IsNull() then return end
        local ability = self:GetAbility()
        if ability and ability:IsNull() then ability = nil end
		local damage = {
			victim = parent,
			attacker = caster,
			damage = (self.dot_damage or 0) * (self.interval or 0.4),
			damage_type = DAMAGE_TYPE_PURE,
			ability = ability
		}
		ApplyDamage( damage )
	end
end

function modifier_frisk_e_alt_slow:GetEffectName()
	return "particles/heroes/frisk/frisk_e_alt_slow.vpcf"
end

function modifier_frisk_e_alt_slow:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end


modifier_frisk_e_alt_buff = class({})

function modifier_frisk_e_alt_buff:IsHidden() return false end
function modifier_frisk_e_alt_buff:IsDebuff() return false end
function modifier_frisk_e_alt_buff:IsStunDebuff() return false end
function modifier_frisk_e_alt_buff:IsPurgable() return true end

function modifier_frisk_e_alt_buff:OnCreated( kv )
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.as = ability:GetSpecialValueFor( "bonus_attack_speed" )
        self.duration = ability:GetSpecialValueFor( "as_duration" )
    else
        self.as = tonumber(kv and kv.as) or 0
        self.duration = tonumber(kv and kv.as_dur) or 1.0
    end
end

function modifier_frisk_e_alt_buff:OnRefresh( kv )
    local ability = self:GetAbility()
    if ability and not ability:IsNull() then
        self.as = ability:GetSpecialValueFor( "bonus_attack_speed" )
        self.duration = ability:GetSpecialValueFor( "as_duration" )
    elseif kv then
        if kv.as then self.as = tonumber(kv.as) or self.as end
        if kv.as_dur then self.duration = tonumber(kv.as_dur) or self.duration end
    end
end

function modifier_frisk_e_alt_buff:DeclareFunctions()
	local funcs = {
		MODIFIER_PROPERTY_PRE_ATTACK,
		MODIFIER_EVENT_ON_ATTACK,
		MODIFIER_EVENT_ON_ATTACK_FINISHED,
        MODIFIER_EVENT_ON_ATTACK_CANCELLED,

		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}

	return funcs
end

function modifier_frisk_e_alt_buff:GetModifierPreAttack( params )
	if IsServer() then
        if not params then return end
		if not self.HasAttacked then
			self.record = params.record
		end
        local caster = self:GetCaster()
		if not caster or caster:IsNull() or params.target ~= caster then
			self.attackOther = true
		end
	end
end

function modifier_frisk_e_alt_buff:OnAttack( params )
	if IsServer() then
        if not params or params.attacker ~= self:GetParent() then return end
		if params.record ~= self.record then return end
		self:SetDuration(self.duration or 1.0, true)
		self.HasAttacked = true
	end
end

function modifier_frisk_e_alt_buff:OnAttackCancelled( params )
    if IsServer() then
        if not params or params.attacker ~= self:GetParent() then return end
        if not self.HasAttacked then
            self:Destroy()
        end
    end
end

function modifier_frisk_e_alt_buff:OnAttackFinished( params )
	if IsServer() then
        if not params then return end
		if params.attacker ~= self:GetParent() then return end
		if not self.HasAttacked then
			self:Destroy()
		end
		if self.attackOther then
			self:Destroy()
		end
	end
end

function modifier_frisk_e_alt_buff:GetModifierAttackSpeedBonus_Constant()
	if IsServer() then
        local parent = self:GetParent()
        local caster = self:GetCaster()
        if not parent or parent:IsNull() or not caster or caster:IsNull() then
            return 0
        end
		if parent:GetAggroTarget() == caster then
			return self.as or 0
		else
			return 0
		end
	end

	return self.as or 0
end

function modifier_frisk_e_alt_buff:GetEffectName()
	return "particles/heroes/frisk/frisk_e_alt_buff.vpcf"
end

function modifier_frisk_e_alt_buff:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end