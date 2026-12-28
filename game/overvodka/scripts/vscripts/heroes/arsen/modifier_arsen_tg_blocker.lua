modifier_arsen_tg_blocker = class({})

--------------------------------------------------------------------------------
-- Classifications
function modifier_arsen_tg_blocker:IsHidden()
	return true
end

function modifier_arsen_tg_blocker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------
-- Initializations
function modifier_arsen_tg_blocker:OnCreated( kv )
	if not IsServer() then return end

	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	if kv and kv.model == 1 then
		local caster = self:GetCaster()
		local model = "models/arsen/arsen_arena.vmdl"
		if kv.has_skin == 1 or (caster and not caster:IsNull() and caster:HasModifier( "modifier_overvodka_store_skin_9" )) then
			model = "models/arsen/arsen_skin/arsen_skin_arena.vmdl"
		end

		-- replace model for even soldiers
		parent:SetOriginalModel( model )
		parent:SetRenderAlpha( 0 )
		parent:SetModelScale( 1.4 )
		parent.model = 1
	end
end

function modifier_arsen_tg_blocker:OnRefresh( kv )
end

function modifier_arsen_tg_blocker:OnRemoved()
end

function modifier_arsen_tg_blocker:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() then
		parent:AddNoDraw()
		Timers:CreateTimer( FrameTime(), function()
			if parent and not parent:IsNull() then
				UTIL_Remove( parent )
			end
		end )
	end
end

--------------------------------------------------------------------------------
-- Status Effects
function modifier_arsen_tg_blocker:CheckState()
	local state = {
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_NO_TEAM_MOVE_TO] = true,
		[MODIFIER_STATE_NO_TEAM_SELECT] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_UNTARGETABLE] = true,
	}

	return state
end