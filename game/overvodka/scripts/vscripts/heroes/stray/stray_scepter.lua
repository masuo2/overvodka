stray_scepter = class({})
LinkLuaModifier( "modifier_stray_scepter", "heroes/stray/stray_scepter", LUA_MODIFIER_MOTION_NONE )

function stray_scepter:Precache( context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_spectre.vsndevts", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_spectre/spectre_haunt.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/stray/stray_scepter_ring.vpcf", context )
end

function stray_scepter:Spawn()
	if not IsServer() then return end
end

function stray_scepter:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not IsValid(caster) then return end
	local duration = self:GetSpecialValueFor( "duration" )
	local outgoing = self:GetSpecialValueFor( "illusion_damage_outgoing" )
	local incoming = self:GetSpecialValueFor( "illusion_damage_incoming" )
	local distance = 70
	local all_heroes = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetAbsOrigin(),
		nil,
		FIND_UNITS_EVERYWHERE,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_INVULNERABLE + DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_OUT_OF_WORLD,
		0,
		false
	)
	local heroes = {}
	for _, hero in ipairs(all_heroes) do
		if IsValid(hero) and hero:IsRealHero() and not hero:IsIllusion() and hero:IsAlive() then
			heroes[#heroes + 1] = hero
		end
	end

	if not global_sounds_muted then
		EmitGlobalSound("stray_scepter")
	end
    if caster:HasModifier("modifier_stray_r") or caster:HasModifier("modifier_stray_r_dota") then
        caster:StopSound("stray_r")
    end
	if #heroes < 1 then return end

	local ring_fx = ParticleManager:CreateParticle( "particles/heroes/stray/stray_scepter_ring.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster )
	ParticleManager:SetParticleControl( ring_fx, 1, Vector(10000, 1, 10000 ) )
	ParticleManager:ReleaseParticleIndex( ring_fx )

	local illusions = OvervodkaCreateIllusions(
		caster,
		caster,
		{
			outgoing_damage = outgoing,
			incoming_damage = incoming,
			duration = duration,
		},
		#heroes,
		distance,
		false,
		true
	)
	if type(illusions) ~= "table" then return end
	
	for i, hero in ipairs(heroes) do
		local illusion = illusions[i]
		if IsValid(illusion, hero) then
			illusion:SetOwner(caster)
			illusion:SetControllableByPlayer( -1, false )
			FindClearSpaceForUnit( illusion, hero:GetAbsOrigin(), false )
			EmitSoundOn( "Hero_Spectre.Haunt", illusion )
		end
	end
	self:SetContextThink( DoUniqueString( "stray_scepter" ), function()
		if not IsValid(self, caster) then return end
		for i, hero in ipairs(heroes) do
			local illusion = illusions[i]
			if IsValid(illusion, hero) and illusion:IsAlive() and hero:IsAlive() then
				illusion:AddNewModifier(
					caster,
					self,
					"modifier_stray_scepter",
					{
						duration = duration,
						target = hero:entindex(),
					}
				)
			elseif IsValid(illusion) and illusion:IsAlive() then
				illusion:ForceKill(false)
			end
		end
	end, FrameTime()*2)
end

modifier_stray_scepter = class({})

function modifier_stray_scepter:IsHidden()
	return true
end
function modifier_stray_scepter:IsPurgable()
	return false
end

function modifier_stray_scepter:OnCreated( kv )
	if not IsServer() then return end
	local ability = self:GetAbility()
	local delay = IsValid(ability) and ability:GetSpecialValueFor( "attack_delay" ) or 0.5
	self.target = kv and kv.target and EntIndexToHScript( kv.target ) or nil
	self.distance = 70
	self:SetStackCount(1)
	self:StartIntervalThink( math.max(delay, 0.03) )
end

function modifier_stray_scepter:OnRefresh( kv )
end

function modifier_stray_scepter:OnRemoved()
end

function modifier_stray_scepter:OnDestroy()
	if not IsServer() then return end
end

function modifier_stray_scepter:CheckState()
	local state = {
		[MODIFIER_STATE_DISARMED] = self:GetStackCount() == 1,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
		[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY] = true,
	}
	return state
end

function modifier_stray_scepter:OnIntervalThink()
	if not IsServer() then return end
	if self:GetStackCount() == 1 then
		self:SetStackCount(0)
		self:StartIntervalThink( 0.1 )
	else
		self:FollowThink()
	end
end

function modifier_stray_scepter:FollowThink()
	local parent = self:GetParent()
	if not IsValid(parent) or not parent:IsAlive() then
		self:Destroy()
		return
	end
	if not IsValid(self.target) or not self.target:IsAlive() then
		parent:ForceKill( false )
		self:Destroy()
		return
	end
	local caster = self:GetCaster()
	if not IsValid(caster) then
		parent:ForceKill( false )
		self:Destroy()
		return
	end

	local origin = self.target:GetAbsOrigin()
	local seen = caster:CanEntityBeSeenByMyTeam( self.target )

	if not seen then
		if (parent:GetAbsOrigin() - origin):Length2D() > self.distance / 2 then
			parent:MoveToPosition( origin )
		end
	else
		if parent:GetAggroTarget() ~= self.target then
			ExecuteOrderFromTable({
				UnitIndex = parent:entindex(),
				OrderType = DOTA_UNIT_ORDER_ATTACK_TARGET,
				TargetIndex = self.target:entindex(),
			})
		end
	end
end