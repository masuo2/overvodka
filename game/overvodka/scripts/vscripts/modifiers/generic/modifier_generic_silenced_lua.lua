modifier_generic_silenced_lua = class({})

function modifier_generic_silenced_lua:IsDebuff() return true end
function modifier_generic_silenced_lua:IsStunDebuff() return true end

function modifier_generic_silenced_lua:OnCreated( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if kv and kv.duration then
		local resist = math.max(0, 1 - parent:GetStatusResistance())
		local duration = kv.duration * resist
		if duration <= 0 then
			self:Destroy()
			return
		end
		self:SetDuration( duration, true )
	end

	local pfx_name = (kv and kv.particle) or "particles/generic_gameplay/generic_silenced.vpcf"
	if pfx_name and pfx_name ~= "" then
		local particle = ParticleManager:CreateParticle(pfx_name, PATTACH_OVERHEAD_FOLLOW, parent)
		self:AddParticle(particle, false, false, -1, false, false)
	end
end

function modifier_generic_silenced_lua:OnRefresh( kv )
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if kv and kv.duration then
		local resist = math.max(0, 1 - parent:GetStatusResistance())
		local duration = kv.duration * resist
		if duration <= 0 then return end
		self:SetDuration( duration, true )
	end
end

function modifier_generic_silenced_lua:CheckState()
	return {
		[MODIFIER_STATE_SILENCED] = true,
	}
end
