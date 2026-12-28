eldzhey_q = class({})
LinkLuaModifier( "modifier_eldzhey_q", "heroes/eldzhey/eldzhey_q", LUA_MODIFIER_MOTION_NONE )

function eldzhey_q:Precache( context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_terrorblade.vsndevts", context )
	PrecacheResource( "particle", "particles/units/heroes/hero_terrorblade/terrorblade_mirror_image.vpcf", context )
	PrecacheResource( "particle", "particles/heroes/eldzhey/eldzhey_q_illusion_status.vpcf", context)
	PrecacheResource("soundfile", "soundevents/heroes/eldzhey_sounds.vsndevts", context)
end

function eldzhey_q:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local duration = self:GetSpecialValueFor( "illusion_duration" )
	if GetMapName() == "overvodka_5x5" then
		duration = duration + self:GetSpecialValueFor( "dota_bonus_duration" )
	end
	local outgoing = self:GetSpecialValueFor( "illusion_outgoing_damage" )
	local incoming = self:GetSpecialValueFor( "illusion_incoming_damage" )
	local distance = 72
	local num = self:GetSpecialValueFor( "num" )
	if num <= 0 or duration <= 0 then return end

	local illusions = OvervodkaCreateIllusions(
		caster,
		caster,
		{
			outgoing_damage = outgoing,
			incoming_damage = incoming,
			duration = duration,
		},
		num,
		distance,
		false,
		true
	)
	if not illusions or #illusions == 0 then return end

	Timers:CreateTimer( FrameTime() * 2, function()
		if not caster or caster:IsNull() then return end
		local ability = (self and not self:IsNull()) and self or nil
		local sound_played = false
		for _, illusion in ipairs( illusions ) do
			if illusion and not illusion:IsNull() and illusion:IsAlive() then
				illusion:AddNewModifier(
					caster,
					ability,
					"modifier_eldzhey_q",
					{ duration = duration }
				)
				if not sound_played then
					EmitSoundOn( "tima", illusion )
					sound_played = true
				end
			end
		end
	end )
end

modifier_eldzhey_q = class({})

function modifier_eldzhey_q:IsHidden() return true end
function modifier_eldzhey_q:IsPurgable() return false end

function modifier_eldzhey_q:GetEffectName()
	return "particles/units/heroes/hero_terrorblade/terrorblade_mirror_image.vpcf"
end

function modifier_eldzhey_q:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_eldzhey_q:GetStatusEffectName()
	return "particles/heroes/eldzhey/eldzhey_q_illusion_status.vpcf"
end

function modifier_eldzhey_q:StatusEffectPriority()
	return MODIFIER_PRIORITY_SUPER_ULTRA
end
