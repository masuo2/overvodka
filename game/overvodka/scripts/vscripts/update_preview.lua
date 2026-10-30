if UpdatePreview == nil then
    UpdatePreview = {}
end

function UpdatePreview:Init()
    if self.isInitialized then return end
    self.isInitialized = true

    self.statusRequests = {}
    self.completedByPlayerID = {}

    CustomGameEventManager:RegisterListener("update_preview_request_status", function(_, event)
        self:OnRequestStatus(event)
    end)
    CustomGameEventManager:RegisterListener("update_preview_action", function(_, event)
        self:OnAction(event)
    end)
end

function UpdatePreview:GetPlayerContext(event)
    local playerID = tonumber(event and event.PlayerID)
    if not playerID or playerID < 0 or not PlayerResource:IsValidPlayerID(playerID) then
        return nil
    end

    local player = PlayerResource:GetPlayer(playerID)
    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID) or 0)
    if not player or steamID == "0" then
        return nil
    end

    return playerID, player, steamID
end

function UpdatePreview:OnRequestStatus(event)
    local playerID, _, steamID = self:GetPlayerContext(event)
    if not playerID or self.statusRequests[playerID] or self.completedByPlayerID[playerID] then
        return
    end

    self.statusRequests[playerID] = true
    Server:SendRequest(
        SERVER_URL .. "get_update_preview_status",
        { SteamID = steamID },
        function(body)
            self.statusRequests[playerID] = nil
            if not body or not body.success or not body.should_show then return end

            local player = PlayerResource:GetPlayer(playerID)
            if player then
                CustomGameEventManager:Send_ServerToPlayer(player, "update_preview_show", {})
            end
        end
    )
end

function UpdatePreview:OnAction(event)
    local playerID, player, steamID = self:GetPlayerContext(event)
    if not playerID or self.completedByPlayerID[playerID] then return end

    local action = tostring(event.action or "")
    if action ~= "claim" and action ~= "close" then return end

    self.completedByPlayerID[playerID] = true

    if action == "claim" then
        CustomGameEventManager:Send_ServerToPlayer(player, "update_preview_open_daily_roulette", {})
    end

    Server:SendRequest(
        SERVER_URL .. "record_update_preview_action",
        { SteamID = steamID, action = action }
    )
end

UpdatePreview:Init()
