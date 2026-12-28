macan_shard = class({})

function macan_shard:Precache( context )
	PrecacheResource( "soundfile", "soundevents/heroes/macan_sounds.vsndevts", context )
	PrecacheResource( "soundfile", "soundevents/game_sounds_heroes/game_sounds_terrorblade.vsndevts", context )
end

function macan_shard:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end

	local duration = self:GetSpecialValueFor( "illusion_duration" )
	local outgoing = self:GetSpecialValueFor( "illusion_outgoing_damage" )
	local incoming = self:GetSpecialValueFor( "illusion_incoming_damage" )
	local distance = 300
	local num_illusions = 8
	local angle_step = 360 / num_illusions
	local origin = caster:GetAbsOrigin()

	local illusions = OvervodkaCreateIllusions(
		caster,
		caster,
		{
			outgoing_damage = outgoing,
			incoming_damage = incoming,
			duration = duration,
		},
		num_illusions,
		0,
		false,
		true
	)

	if illusions then
		for i, illusion in ipairs( illusions ) do
			if illusion and not illusion:IsNull() then
				local angle = math.rad( angle_step * (i - 1) )
				local spawn_pos = origin + Vector( math.cos( angle ), math.sin( angle ), 0 ) * distance
				FindClearSpaceForUnit( illusion, GetGroundPosition( spawn_pos, illusion ), false )
			end
		end
	end

	EmitSoundOn( "sdvg", caster )
	EmitSoundOn( "Hero_Terrorblade.ConjureImage", caster )
end