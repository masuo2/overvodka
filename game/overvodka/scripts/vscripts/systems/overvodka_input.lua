OvervodkaInput = OvervodkaInput or {}
OvervodkaInput.ctrl_down = OvervodkaInput.ctrl_down or {}

function OvervodkaInput:IsCtrlDown(player_id)
	if player_id == nil then return false end
	return self.ctrl_down[player_id] == true
end

if IsServer() then
	CustomGameEventManager:RegisterListener("overvodka_ctrl_state_changed", function(_, keys)
		local player_id = keys.PlayerID
		if player_id == nil then return end
		OvervodkaInput.ctrl_down[player_id] = keys.ctrl_down == 1
	end)
end

return OvervodkaInput
