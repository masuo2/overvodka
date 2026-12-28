peterka_r = class({})

function peterka_r:Precache(context)
	PrecacheResource("particle", "particles/heroes/5opka/peterka_r_projectile.vpcf", context)
	PrecacheResource("particle", "particles/heroes/5opka/peterka_r_cast.vpcf", context)
end


LinkLuaModifier( "modifier_peterka_r_thinker", "heroes/5opka/peterka_r", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier("modifier_peterka_r_scepter", "heroes/5opka/peterka_r", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_peterka_r_scepter_wave", "heroes/5opka/peterka_r", LUA_MODIFIER_MOTION_NONE)

function peterka_r:GetIntrinsicModifierName()
	return "modifier_peterka_r_scepter"
end

function peterka_r:Spawn()
	CustomIndicator:RegisterLinear(self, { geometry = function(ability, origin, direction, position)
		local radius = ability:GetSpecialValueFor("radius")
		local start = position - direction * radius
		return start, start + direction * ability:GetSpecialValueFor("distance"), radius + ability:GetSpecialValueFor("collision_radius")
	end })
end

function peterka_r:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not IsValid(caster) then return end
	local point = self:GetCursorPosition()
	local origin = caster:GetAbsOrigin()
	local delta = point - origin
	delta.z = 0
	if delta:Length2D() < 1e-3 then
		local fwd = caster:GetForwardVector()
		fwd.z = 0
		if fwd:Length2D() < 1e-3 then fwd = Vector(1, 0, 0) end
		point = origin + fwd:Normalized()
	end
	CreateModifierThinker(caster, self, "modifier_peterka_r_thinker", {}, point, caster:GetTeamNumber(), false)
	self:PlayEffects()
end

function peterka_r:OnProjectileHit_ExtraData( target, location, extraData )
	if not IsServer() then return true end
	if not IsValid(target) or not extraData then return true end
	local caster = self:GetCaster()
	if not IsValid(caster) then return true end
	local is_real_hero = target:IsRealHero()
	local enemies = FindUnitsInRadius(
		caster:GetTeamNumber(), location, nil,
		extraData.radius or 0, DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, 0, 0, false
	)
	local damageTable = {
		attacker = caster,
		damage = extraData.damage or 0,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = self, 
	}
	for _,enemy in pairs(enemies) do
		if IsValid(enemy) and enemy:IsAlive() then
			damageTable.victim = enemy
			ApplyDamage(damageTable)
		end
	end
	if is_real_hero and IsValid(caster) then
		local gold = self:GetSpecialValueFor("gold_per_hit")
		if gold > 0 then
			caster:ModifyGold(gold, false, 0)
		end
	end
	return true
end

function peterka_r:PlayEffects()
	local particle_cast = "particles/heroes/5opka/peterka_r_cast.vpcf"
	local sound_cast = "5opka_r_"..RandomInt(1,2)
	local effect_cast = ParticleManager:CreateParticle( particle_cast, PATTACH_ABSORIGIN_FOLLOW, self:GetCaster() )
	ParticleManager:SetParticleControlEnt(
		effect_cast,
		0,
		self:GetCaster(),
		PATTACH_POINT_FOLLOW,
		"attach_attack1",
		Vector(0,0,0),
		true
	)
	ParticleManager:ReleaseParticleIndex( effect_cast )
	if not global_sounds_muted then
		EmitGlobalSound( sound_cast )
	end
end

modifier_peterka_r_thinker = class({})

function modifier_peterka_r_thinker:IsHidden() return true end
function modifier_peterka_r_thinker:IsDebuff() return false end
function modifier_peterka_r_thinker:IsPurgable() return false end

function modifier_peterka_r_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		local caster = self:GetCaster()
		local parent = self:GetParent()
		if not IsValid(ability, caster, parent) then
			self:Destroy()
			return
		end
		local duration = ability:GetSpecialValueFor( "duration" )
		self.radius = ability:GetSpecialValueFor( "radius" )
		local speed = ability:GetSpecialValueFor( "speed" )
		local distance = ability:GetSpecialValueFor( "distance" )
		local machines_per_sec = ability:GetSpecialValueFor( "machines_per_sec" )
		if machines_per_sec <= 0 or speed <= 0 or distance <= 0 then
			self:Destroy()
			return
		end
		local collision_radius = ability:GetSpecialValueFor( "collision_radius" )
		local splash_radius = ability:GetSpecialValueFor( "splash_radius" )
		local splash_damage = ability:GetSpecialValueFor( "damage" )
		local projectile_name = "particles/heroes/5opka/peterka_r_projectile.vpcf"
		local interval = 1/machines_per_sec
		local center = parent:GetAbsOrigin()
		local direction = (center - caster:GetAbsOrigin())
		direction.z = 0
		if direction:Length2D() < 1e-3 then
			direction = caster:GetForwardVector()
			direction.z = 0
			if direction:Length2D() < 1e-3 then direction = Vector(1, 0, 0) end
		end
		direction = direction:Normalized()
		parent:SetForwardVector( direction )
		self.spawn_vector = parent:GetRightVector()
		self.center_start = center - direction*self.radius
		self.projectile_info = {
			Source = caster,
			Ability = ability,
			
		    bDeleteOnHit = true,
		    
		    iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
		    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,
		    iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		    
		    EffectName = projectile_name,
		    fDistance = distance,
		    fStartRadius = collision_radius,
		    fEndRadius = collision_radius,
			vVelocity = direction * speed,

			ExtraData = {
				radius = splash_radius,
				damage = splash_damage,
			}
		}
		self:SetDuration( duration, false )
		self:StartIntervalThink( interval )
		self:OnIntervalThink()
	end
end
function modifier_peterka_r_thinker:CheckState()
	return {
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end
function modifier_peterka_r_thinker:OnRefresh( kv )
end

function modifier_peterka_r_thinker:OnDestroy( kv )
	if IsServer() then
		if IsValid(self:GetParent()) then
			UTIL_Remove( self:GetParent() )
		end
	end
end


function modifier_peterka_r_thinker:OnIntervalThink()
	if not IsServer() then return end
	if not IsValid(self:GetCaster(), self:GetAbility(), self:GetParent()) then
		self:Destroy()
		return
	end
	local spawn = self.center_start + self.spawn_vector*RandomInt( -self.radius, self.radius )
	self.projectile_info.vSpawnOrigin = spawn
	ProjectileManager:CreateLinearProjectile(self.projectile_info)
end

modifier_peterka_r_scepter = class({})

function modifier_peterka_r_scepter:IsHidden()       return true end
function modifier_peterka_r_scepter:IsPurgable()     return false end
function modifier_peterka_r_scepter:RemoveOnDeath()  return false end

function modifier_peterka_r_scepter:DeclareFunctions()
    return { MODIFIER_EVENT_ON_ABILITY_EXECUTED }
end

function modifier_peterka_r_scepter:OnAbilityExecuted(params)
    if not IsServer() then return end
    local caster = self:GetParent()
    local self_ability = self:GetAbility()
    if not IsValid(caster, self_ability) or caster:IsIllusion() or self_ability:GetLevel() < 1 then return end
	if not caster:HasScepter() then return end
	if not IsValid(params.target, params.ability) then return end
	if params.target:GetTeamNumber() == caster:GetTeamNumber() then return end
    local ability = params.ability
    if params.unit ~= caster then return end
    if ability == self_ability or ability:IsToggle() or ability:IsPassive() then return end
    local pt = params.target:GetAbsOrigin()
    caster:AddNewModifier(caster, self_ability, "modifier_peterka_r_scepter_wave", {
        duration = self_ability:GetSpecialValueFor("duration_scepter"),
        tx = pt.x, ty = pt.y,
    })
end

modifier_peterka_r_scepter_wave = class({})

function modifier_peterka_r_scepter_wave:IsHidden()    return true end
function modifier_peterka_r_scepter_wave:IsPurgable()  return false end

function modifier_peterka_r_scepter_wave:OnCreated(kv)
    if not IsServer() then return end
    local caster  = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(caster, ability) then
        self:Destroy()
        return
    end
    self.origin = caster:GetAbsOrigin()
    
    self.speed           = ability:GetSpecialValueFor("speed")
    self.distance        = ability:GetSpecialValueFor("distance_scepter")
    self.collision_rad   = ability:GetSpecialValueFor("collision_radius")
    self.splash_radius   = ability:GetSpecialValueFor("splash_radius")
    self.splash_damage   = ability:GetSpecialValueFor("damage")
    self.radius          = ability:GetSpecialValueFor("radius_scepter")
    if self.speed <= 0 or self.distance <= 0 then
        self:Destroy()
        return
    end
    
    local machines_per_sec = 18
    self.interval = 1 / machines_per_sec
    kv = kv or {}
    local tx = kv.tx or self.origin.x
    local ty = kv.ty or self.origin.y
    local targetPt = Vector(tx, ty, 0)
    local dir = (targetPt - self.origin)
    dir.z = 0
    if dir:Length2D() < 1e-3 then
        dir = caster:GetForwardVector()
        dir.z = 0
        if dir:Length2D() < 1e-3 then dir = Vector(1, 0, 0) end
    end
    self.direction = dir:Normalized()
    
    self.perp_vector = Vector(-self.direction.y, self.direction.x, 0):Normalized()
    
    self.proj = {
        Ability           = ability,
        EffectName        = "particles/heroes/5opka/peterka_r_projectile.vpcf",
        iUnitTargetTeam   = DOTA_UNIT_TARGET_TEAM_ENEMY,
        iUnitTargetType   = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        iUnitTargetFlags  = 0,
        bDeleteOnHit      = true,
        fDistance         = self.distance,
        fStartRadius      = self.collision_rad,
        fEndRadius        = self.collision_rad,
        vVelocity         = self.direction * self.speed,
        Source            = caster,
        ExtraData         = { radius = self.splash_radius, damage = self.splash_damage },
    }
    
    self:StartIntervalThink(self.interval)
    self:OnIntervalThink()
end

function modifier_peterka_r_scepter_wave:OnRefresh(kv)
    self:OnCreated(kv)
end

function modifier_peterka_r_scepter_wave:OnIntervalThink()
    if not IsServer() then return end
    local caster = self:GetParent()
    local ability = self:GetAbility()
    if not IsValid(caster, ability) or not caster:IsAlive() then
        self:Destroy()
        return
    end
    
    local offset = RandomFloat(-self.radius, self.radius)
    local spawnPos = self.origin + self.perp_vector * offset
    spawnPos.z = GetGroundHeight(spawnPos, caster) + 50
    
    self.proj.vSpawnOrigin = spawnPos
    ProjectileManager:CreateLinearProjectile(self.proj)
end