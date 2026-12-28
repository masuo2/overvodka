require("server/server_settings")

local NEWCOMER_EXPERIMENT_TEST_STEAM_ID = 1362960359

if Server == nil then
	Server = class({})
end

local function GetSystemDateTime()
    local first, second, third = tostring(GetSystemDate()):match("^(%d+)[/%-](%d+)[/%-](%d+)$")
    local hour, minute, secondOfMinute = tostring(GetSystemTime()):match("^(%d+):(%d+):(%d+)$")
    if not first or not hour then return nil end

    local year, month, day
    if #first == 4 then
        year, month, day = tonumber(first), tonumber(second), tonumber(third)
    else
        month, day, year = tonumber(first), tonumber(second), tonumber(third)
        if year < 100 then year = year + 2000 end
    end

    return string.format("%04d-%02d-%02d %02d:%02d:%02d", year, month, day, hour, minute, secondOfMinute)
end

function Server:ApplyLocalPrimePrivilege(PlayerID, SteamID)
    local player = self.Players[PlayerID]
    if not player then return end

    if table.contains(SERVER_PLAYERS_WITH_PERMANENT_PRIVILEGES, SteamID) then
        player.ServerData.active = true
        player.ServerData.permanent = true
        return
    end

    local grant = SERVER_PLAYERS_WITH_TEMPORARY_PRIVILEGES[SteamID]
    local now = grant and GetSystemDateTime()
    if now and now >= grant.starts_at and now < grant.expires_at then
        player.ServerData.active = true
        player.ServerData.permanent = false
        player.ServerData.end_date = grant.expires_at
    end
end

function Server:Init()
    cprint('[Server] Module is active!')
    self.bStarted = true

    self.bGameEnded = false

    self.Players = {}
    self:PublishHeroPickHintConfig()

    ListenToGameEvent('player_connect_full', Dynamic_Wrap(Server, 'OnPlayerConnected'), self)
    ListenToGameEvent('npc_spawned', Dynamic_Wrap(Server, 'OnNPCSpawned'), self)
    ListenToGameEvent("player_disconnect", Dynamic_Wrap( Server, "OnPlayerDisconnected" ), self )

    CustomGameEventManager:RegisterListener("player_want_tip", function(source, event) self:OnPlayerWantTip(event) end)
    CustomGameEventManager:RegisterListener("player_doubled_rating", function(source, event) self:OnPlayerDoubledRating(event) end)
    CustomGameEventManager:RegisterListener("server_get_leaderboard_info", function(source, event) self:OnAttemptGetLeaderboardInfo(event) end)

    CustomGameEventManager:RegisterListener("player_want_toggle_mute", function(source, event) self:OnPlayerWantToggleMute(event) end)

    CustomGameEventManager:RegisterListener("server_get_profile_stats", function(source, event) self:OnAttemptGetProfileStats(event) end)


    self.ThinkerEnt = SpawnEntityFromTableSynchronous("info_target", {targetname="server_thinker"})
end

function Server:PublishHeroPickHintConfig()
    local HeroesKV = LoadKeyValues("scripts/npc/npc_heroes_custom.txt") or {}
    local Heroes = HeroesKV.DOTAHeroes or HeroesKV
    local EasyHeroIDs = {}
    local EasyHeroCount = 0

    for HeroName, HeroData in pairs(Heroes) do
        if type(HeroData) == "table" then
            local Complexity = tonumber(HeroData.Complexity or HeroData.complexity)
            if Complexity == 1 then
                local HeroID = DOTAGameManager:GetHeroIDByName(HeroName)
                if HeroID and HeroID > 0 then
                    EasyHeroIDs[tostring(HeroID)] = 1
                    EasyHeroCount = EasyHeroCount + 1
                end
            end
        end
    end

    CustomNetTables:SetTableValue("hero_pick_hint", "config", {
        easy_hero_ids = EasyHeroIDs,
        easy_hero_count = EasyHeroCount,
    })
end

function Server:OnGameEnded(Teams, VictoryTeam)
  local isToolsMode = IsInToolsMode()

  if GameRules:IsCheatMode() and not isToolsMode then
    OvervodkaGameMode:FinalizeGameEnd(VictoryTeam)
    return
  end

  if self.bGameEnded then return end
  self.bGameEnded = true

  local pendingGameEndRequests = 0
  local requestsDispatched = false
  local gameFinalized = false

  local function FinalizeGameEndOnce()
    if gameFinalized then return end
    gameFinalized = true
    Timers:CreateTimer(0.03, function()
      OvervodkaGameMode:FinalizeGameEnd(VictoryTeam)
    end)
  end

  local function CompleteGameEndRequest()
    pendingGameEndRequests = math.max(0, pendingGameEndRequests - 1)
    if requestsDispatched and pendingGameEndRequests == 0 then
      FinalizeGameEndOnce()
    end
  end

  Teams = Teams or {}

  local shouldSave = isToolsMode or (#Teams > 0)
  local category = GetCurrentCategory()

  if isToolsMode then
    if category == GAME_CATEGORY_DEFINITIONS.NONE then
      category = GAME_CATEGORY_DEFINITIONS.SOLO
    end
  else
    if category == GAME_CATEGORY_DEFINITIONS.NONE then
      shouldSave = false
    elseif category == GAME_CATEGORY_DEFINITIONS.SOLO then
      if #Teams < 3 then shouldSave = false end
    elseif category == GAME_CATEGORY_DEFINITIONS.DUO or category == GAME_CATEGORY_DEFINITIONS.DOTA then
      if #Teams < 2 then shouldSave = false end
    end

    if Is5v5() then
      local ValidPlayers = OvervodkaGameMode:GetValidTeamPlayers() or {}
      local fullTeams = 0
      for _, list in pairs(ValidPlayers) do
        if type(list) == "table" and #list >= 3 then
          fullTeams = fullTeams + 1
        end
      end
      if fullTeams < 2 then
        shouldSave = false
      end
    end
  end

  if shouldSave then
    print("[Server] Saving data to server!")
    local MatchID = tostring(GameRules:Script_GetMatchID())
    if isToolsMode then
      -- Tools matches normally share MatchID=0. A fresh positive ID lets the
      -- backend distinguish the first and second local test matches.
      MatchID = "9000000000" .. string.format("%08d", RandomInt(0, 99999999))
    end

    local CountNotLeaved = 0
    for PlayerID, _ in pairs(self.Players or {}) do
      if PlayerResource:IsValidPlayerID(PlayerID) and
         PlayerResource:GetConnectionState(PlayerID) ~= DOTA_CONNECTION_STATE_ABANDONED then
        CountNotLeaved = CountNotLeaved + 1
      end
    end

    for PlayerID, PlayerInfo in pairs(self.Players or {}) do
      if PlayerResource:IsValidPlayerID(PlayerID) then
        local Hero    = PlayerResource:GetSelectedHeroEntity(PlayerID)
        local HeroName= (Hero and not Hero:IsNull()) and Hero:GetUnitName() or ""
        local Kills   = PlayerResource:GetKills(PlayerID) or 0
        local Deaths  = PlayerResource:GetDeaths(PlayerID) or 0
        local Assists = PlayerResource:GetAssists(PlayerID) or 0
        local SteamID = PlayerResource:GetSteamAccountID(PlayerID) or 0

        local Rating  = self:CalculateRating(PlayerID, Teams, VictoryTeam) or 0
        local bWin = (Is5v5() and (VictoryTeam == PlayerResource:GetTeam(PlayerID))) or (Rating >= 45)
        local bLeaved = PlayerResource:GetConnectionState(PlayerID) == DOTA_CONNECTION_STATE_ABANDONED
        if PlayerInfo and PlayerInfo.doubled and self:IsPlayerSubscribed(PlayerID) then
          Rating = Rating * 2
        end
        if CountNotLeaved <= 4 then
          Rating = Rating / 2
        end
        if bLeaved then
          if Is5v5() then
            Rating = SERVER_RATING_WHEN_ABANDONED_GAME_5V5
          else
            Rating = SERVER_RATING_WHEN_ABANDONED_GAME
          end
        end

        local coins_to_grant = 0
        if not bLeaved then
          local enoughTeams = isToolsMode or
            (category == GAME_CATEGORY_DEFINITIONS.SOLO and #Teams >= 3) or
            ((category == GAME_CATEGORY_DEFINITIONS.DUO or category == GAME_CATEGORY_DEFINITIONS.DOTA) and #Teams >= 2)
          if enoughTeams then
            coins_to_grant = RandomInt(5, 10)
          end
        end

        CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_end_game_rating", { rating = Rating })
        CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_end_game_coins",  { coins  = coins_to_grant })

        if coins_to_grant > 0 and SteamID ~= 0 then
          self:SendRequest(
            SERVER_URL .. "update_balance",
            { SteamID = SteamID, amount = coins_to_grant },
            function(err, body)
              if not err and body and body.success and Store and Store.FetchPlayerData then
                Store:FetchPlayerData(PlayerID)
              end
            end
          )
        end

        if SteamID ~= 0 then
          local RewardPlayerID = PlayerID
          local RewardPlayer = PlayerResource:GetPlayer(RewardPlayerID)

          if isToolsMode and SteamID == NEWCOMER_EXPERIMENT_TEST_STEAM_ID then
            local TestRewardData = {
              state = "teaser",
              experiment_group = "hints_and_reward",
              test_mode = true
            }
            CustomNetTables:SetTableValue("newcomer_reward", tostring(RewardPlayerID), TestRewardData)
          end

          local PlayerData = {
            rating  = Rating,
            heroname= HeroName,
            kills   = Kills,
            deaths  = Deaths,
            assists = Assists,
            win     = bWin,
            leaved  = bLeaved
          }
          pendingGameEndRequests = pendingGameEndRequests + 1
          self:SendRequest(
            SERVER_URL.."game_ended",
            { SteamID = SteamID, MatchID = MatchID, Category = category, PlayerData = PlayerData },
            function(ResultData)
              local RewardData = ResultData and ResultData.newcomer_reward
              if not RewardData or RewardData.state == nil or RewardData.state == "none" then
                print("[NewcomerReward] No popup state for SteamID " .. tostring(SteamID))
                CompleteGameEndRequest()
                return
              end

              print("[NewcomerReward] Showing state " .. tostring(RewardData.state) .. " for SteamID " .. tostring(SteamID))
              CustomNetTables:SetTableValue(
                "newcomer_reward",
                tostring(RewardPlayerID),
                RewardData
              )

              if RewardPlayer then
                CustomGameEventManager:Send_ServerToPlayer(
                  RewardPlayer,
                  "newcomer_reward_show",
                  RewardData
                )
              end

              if RewardData.state == "granted" and Store and Store.FetchPlayerData then
                Store:FetchPlayerData(RewardPlayerID)
              end

              CompleteGameEndRequest()
            end,
            true
          )
        end
      end
    end
  end

  requestsDispatched = true
  if pendingGameEndRequests == 0 then
    FinalizeGameEndOnce()
  end
end



function Server:CalculateRating(PlayerID, Teams, VictoryTeam)
    local PlayerTeam = PlayerResource:GetTeam(PlayerID)
    local TeamTop = 0
    local bKillsDone = false
    local TeamsCount = #Teams

    local PlayerRank = self:GetPlayerRank(PlayerID)

    if PlayerRank == SERVER_RANKS_DEFINITION.NONE then return 0 end

    for top, Team in ipairs(Teams) do
        if Team.teamID == PlayerTeam then
            TeamTop = top
            if Team.teamScore == 50 then
                bKillsDone = true
            end
            break
        end
    end

    if Is5v5() then
        if VictoryTeam == PlayerTeam then
            TeamTop = 1
        else
            TeamTop = 2
        end
    end

    if TeamTop == 0 then return 0 end

    local CurrentCategory = GetCurrentCategory()

    if CurrentCategory == GAME_CATEGORY_DEFINITIONS.NONE then return 0 end

    local RatingTable = SERVER_RATING[CurrentCategory][TeamTop]

    if RatingTable == nil then return 0 end

    local Rating = 0

    if IsSolo() then
        local bFullTeams = TeamsCount > 6
        if bFullTeams then
            if TeamTop == 1 then
                if bKillsDone then
                    Rating = RandomInt(RatingTable.min_full_kills, RatingTable.max_full_kills)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            elseif TeamTop < 4 then
                if PlayerRank >= SERVER_RANKS_DEFINITION.EPIC then
                    Rating = RandomInt(RatingTable.min_full_after_epic, RatingTable.max_full_after_epic)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            elseif TeamTop < 6 then
                if PlayerRank >= SERVER_RANKS_DEFINITION.EPIC then
                    Rating = RandomInt(RatingTable.min_full_after_epic, RatingTable.max_full_after_epic)
                elseif PlayerRank >= SERVER_RANKS_DEFINITION.GOLD then
                    Rating = RandomInt(RatingTable.min_full_after_gold, RatingTable.max_full_after_gold)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            elseif TeamTop < 8 then
                if PlayerRank >= SERVER_RANKS_DEFINITION.EPIC then
                    Rating = RandomInt(RatingTable.min_full_after_epic, RatingTable.max_full_after_epic)
                elseif PlayerRank >= SERVER_RANKS_DEFINITION.DIAMOND then
                    Rating = RandomInt(RatingTable.min_full_after_diamond, RatingTable.max_full_after_diamond)
                elseif PlayerRank >= SERVER_RANKS_DEFINITION.GOLD then
                    Rating = RandomInt(RatingTable.min_full_after_gold, RatingTable.max_full_after_gold)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            else
                if PlayerRank >= SERVER_RANKS_DEFINITION.EPIC then
                    Rating = RandomInt(RatingTable.min_full_after_epic, RatingTable.max_full_after_epic)
                elseif PlayerRank >= SERVER_RANKS_DEFINITION.DIAMOND then
                    Rating = RandomInt(RatingTable.min_full_after_diamond, RatingTable.max_full_after_diamond)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            end
        else
            if TeamTop == 1 then
                if bKillsDone then
                    Rating = RandomInt(RatingTable.min_less6_kills, RatingTable.max_less6_kills)
                else
                    Rating = RandomInt(RatingTable.min_less6, RatingTable.max_less6)
                end
            else
                Rating = RandomInt(RatingTable.min_less6, RatingTable.max_less6)
            end
        end
    elseif IsDuo() then
        local bFullTeams = TeamsCount > 3
        if bFullTeams then
            if TeamTop == 1 then
                if bKillsDone then
                    Rating = RandomInt(RatingTable.min_full_kills, RatingTable.max_full_kills)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            elseif TeamTop == 2 then
                if PlayerRank >= SERVER_RANKS_DEFINITION.EPIC then
                    Rating = RandomInt(RatingTable.min_full_after_epic, RatingTable.max_full_after_epic)
                else
                    Rating = RandomInt(RatingTable.min_full, RatingTable.max_full)
                end
            else
                if PlayerRank >= SERVER_RANKS_DEFINITION.EPIC then
                    Rating = RandomInt(RatingTable.min_full_after_epic, RatingTable.max_full_after_epic)
                elseif PlayerRank >= SERVER_RANKS_DEFINITION.DIAMOND then
                    Rating = RandomInt(RatingTable.min_full_after_diamond, RatingTable.max_full_after_diamond)
                else
                    Rating = RandomInt(RatingTable.min_full_before_diamond, RatingTable.min_full_before_diamond)
                end
            end
        else
            if TeamTop == 1 then
                if bKillsDone then
                    Rating = RandomInt(RatingTable.min_less3_kills, RatingTable.max_less3_kills)
                else
                    Rating = RandomInt(RatingTable.min_less3, RatingTable.max_less3)
                end
            else
                Rating = RandomInt(RatingTable.min_less3, RatingTable.max_less3)
            end
        end
    elseif Is5v5() then
        Rating = RandomInt(RatingTable.min, RatingTable.max)
    end

    return Rating
end

function Server:GetPlayerRank(PlayerID)
    if not self.Players[PlayerID] then return end

    local Rating = self.Players[PlayerID].loaded == true and self.Players[PlayerID].ServerData.rating or 0

    local Definitions = {
        {
            min = 0,
            max = 1000,
            type = SERVER_RANKS_DEFINITION.BRONZE
        },
        {
            min = 1000,
            max = 2000,
            type = SERVER_RANKS_DEFINITION.SILVER
        },
        {
            min = 2000,
            max = 3000,
            type = SERVER_RANKS_DEFINITION.GOLD
        },
        {
            min = 3000,
            max = 4000,
            type = SERVER_RANKS_DEFINITION.PLATINUM
        },
        {
            min = 4000,
            max = 5000,
            type = SERVER_RANKS_DEFINITION.DIAMOND
        },
        {
            min = 5000,
            max = 6000,
            type = SERVER_RANKS_DEFINITION.EPIC
        },
        {
            min = 6000,
            max = 7000,
            type = SERVER_RANKS_DEFINITION.LEGEND
        },
        {
            min = 7000,
            max = 8000,
            type = SERVER_RANKS_DEFINITION.DIVINE
        },
        {
            min = 8000,
            max = -1,
            type = SERVER_RANKS_DEFINITION.HAMSTERGOD
        },
    }
    for _, RatingInfo in ipairs(Definitions) do
        if Rating >= RatingInfo.min then
            if RatingInfo.max == -1 then
                return RatingInfo.type
            elseif Rating < RatingInfo.max then
                return RatingInfo.type
            end
        end
    end

    return SERVER_RANKS_DEFINITION.NONE
end

function Server:OnPlayerWantToggleMute(event)
    if not event then return end
    local PlayerID = tonumber(event.PlayerID)
    if PlayerID == nil or not self.Players[PlayerID] then return end

    local MutedPlayer = tonumber(event.muted_player)
    if MutedPlayer == nil or not PlayerResource:IsValidPlayerID(MutedPlayer) then return end

    local FindIndex = table.find(self.Players[PlayerID].mutes, MutedPlayer)
    if FindIndex ~= nil then
        table.remove(self.Players[PlayerID].mutes, FindIndex)
    else
        table.insert(self.Players[PlayerID].mutes, MutedPlayer)
    end

    CustomNetTables:SetTableValue("players", "player_".. PlayerID .."_mutes", self.Players[PlayerID].mutes)
end

function Server:OnPlayerWantTip(event)
    if not event then return end
    local PlayerID = tonumber(event.PlayerID)
    if PlayerID == nil or not PlayerResource:IsValidPlayerID(PlayerID) then return end

    local sender = self.Players[PlayerID]
    if not sender then return end

    local TippedPlayer = tonumber(event.tipped_player)
    if TippedPlayer == nil or not PlayerResource:IsValidPlayerID(TippedPlayer) or TippedPlayer == PlayerID then return end

    local CurrentTime = GameRules:GetGameTime()
    if CurrentTime >= sender.TipCooldown then
        sender.TipCooldown = CurrentTime + SERVER_TIP_COOLDOWN

        CustomGameEventManager:Send_ServerToAllClients("player_tipped", {
            tips_player = PlayerID,
            tipped_player = TippedPlayer,
        })
    else
        SendErrorToPlayer(PlayerID, "#PLAYER_HUD_Error_Tip_Cooldown")
    end
end

function Server:OnPlayerDoubledRating(event)
    if not event then return end
    local PlayerID = tonumber(event.PlayerID)
    if PlayerID == nil or not PlayerResource:IsValidPlayerID(PlayerID) then return end

    local player = self.Players[PlayerID]
    if not player or player.doubled then return end
    if not self:IsPlayerSubscribed(PlayerID) then return end

    local now = GameRules:GetGameTime()
    if not player.last_time_double_show or player.last_time_double_show <= 0 or now > player.last_time_double_show then
        return
    end

    local doubleRating = player.ServerData and player.ServerData.double_rating
    local remainingCount = tonumber(doubleRating and doubleRating.count) or 0
    if remainingCount <= 0 then return end

    player.doubled = true
    doubleRating.count = math.max(0, remainingCount - 1)

    local SteamID = PlayerResource:GetSteamAccountID(PlayerID)

    CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_double_rating", {doubled = true})
    self:UpdatePlayerNetTable(PlayerID)

    self:SendRequest(SERVER_URL.."player_used_double_rating", {SteamID=SteamID}, nil, true)
end

function Server:OnNPCSpawned(event)
    if not event.entindex then return end

    local unit = EntIndexToHScript(event.entindex)
    if not unit or unit:IsNull() then return end

    local bIsRespawn = event.is_respawn == 1

    local RealHero = GetRealHero(unit)
    if RealHero and RealHero:IsRealHero() and unit:IsHero() and not DebugPanel:IsDummy(unit) then
		local PlayerID = unit:GetPlayerID()
        if self:IsPlayerSubscribed(PlayerID) then
            self:ApplyPrimeBenefits(PlayerID)
        end
		if not bIsRespawn and self:IsPlayerSubscribed(PlayerID) then
			unit:AddAbility("plus_high_five"):SetLevel(1)
			unit:AddAbility("seasonal_ti11_balloon"):SetLevel(1)
            unit:AddAbility("seasonal_ti11_duel"):SetLevel(1)

            unit:AddNewModifier(unit, nil, "modifier_subscriber_effect", {})
            if unit == RealHero and self.Players[PlayerID].last_time_double_show == 0 then
                self.Players[PlayerID].last_time_double_show = GameRules:GetGameTime() + SERVER_DOUBLE_RATING_TIME

                CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_double_rating_time", {time = self.Players[PlayerID].last_time_double_show})
            end
		end
    end
end

function Server:OnPlayerConnected(event)
    if self.Players[event.PlayerID] == nil and PlayerResource:IsValidPlayerID(event.PlayerID) then
        local SteamID = PlayerResource:GetSteamAccountID(event.PlayerID)
        self.Players[event.PlayerID] = {
            TipCooldown = 0,
            is_admin = DebugPanel:IsDeveloper(event.PlayerID),
            title_status = false,
            loaded = false,
            doubled = false,
            last_time_double_show = 0,
            mutes = {},
            ServerData = {
                SteamID = SteamID
            }
        }

        ChatWheel:LoadPlayer(event.PlayerID, {})
        if SteamID ~= 0 then

            self:ApplyLocalPrimePrivilege(event.PlayerID, SteamID)

            self:UpdatePlayerNetTable(event.PlayerID)
            
            local CurrentCategory = GetCurrentCategory()

            cprint('[Server] Trying to get profile of '..event.PlayerID..' PlayerID and '..SteamID..' SteamID')

            self:SendRequest(SERVER_URL.."get_player_profile_chatwheel", {SteamID=SteamID, Category=CurrentCategory}, function(ResultData)
                self:CreatePlayerProfile(ResultData, event.PlayerID, SteamID)
            end, true)
        end
    end
end


function Server:RefreshPlayerProfile(PlayerID)
    if not PlayerResource:IsValidPlayerID(PlayerID) then return end
    
    local SteamID = PlayerResource:GetSteamAccountID(PlayerID)
    if SteamID == 0 then return end

    cprint('[Server] Refreshing profile for PlayerID ' .. PlayerID)
    
    local CurrentCategory = GetCurrentCategory()
    self:SendRequest(SERVER_URL.."get_player_profile_chatwheel", {SteamID=SteamID, Category=CurrentCategory}, function(ResultData)
        self:CreatePlayerProfile(ResultData, PlayerID, SteamID)
        self:ApplyPrimeBenefits(PlayerID)
    end, true)
end

function Server:ApplyPrimeBenefits(PlayerID)
    if not self:IsPlayerSubscribed(PlayerID) then return end

    local hero = PlayerResource:GetSelectedHeroEntity(PlayerID)
    if not hero or hero:IsNull() then return end

    if not hero:HasAbility("plus_high_five") then
        hero:AddAbility("plus_high_five"):SetLevel(1)
    end
    if not hero:HasAbility("seasonal_ti11_balloon") then
        hero:AddAbility("seasonal_ti11_balloon"):SetLevel(1)
    end
    if not hero:HasAbility("seasonal_ti11_duel") then
        hero:AddAbility("seasonal_ti11_duel"):SetLevel(1)
    end
    if not hero:HasModifier("modifier_subscriber_effect") then
        hero:AddNewModifier(hero, nil, "modifier_subscriber_effect", {})
    end
    if self.Players[PlayerID] and self.Players[PlayerID].last_time_double_show == 0 then
        self.Players[PlayerID].last_time_double_show = GameRules:GetGameTime() + SERVER_DOUBLE_RATING_TIME
        CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_double_rating_time", {time = self.Players[PlayerID].last_time_double_show})
    end
end

function Server:CreatePlayerProfile(data, PlayerID, SteamID)
    if not self.Players[PlayerID] or not data or type(data.Profile) ~= "table" then return end

    cprint('[Server] Creating profile for PlayerID '..PlayerID..' and SteamID '..SteamID)

    self.Players[PlayerID].ServerData = data.Profile
    self.Players[PlayerID].ServerData.SteamID = SteamID

    self:ApplyLocalPrimePrivilege(PlayerID, SteamID)

    self.Players[PlayerID].loaded = true

    if data and data.ChatWheel then
        ChatWheel:LoadPlayer(PlayerID, data.ChatWheel)
    end

    self:UpdatePlayerNetTable(PlayerID)
end

function Server:OnPlayerDisconnected(event)
    if self.bGameEnded == true then return end
    if OvervodkaGameMode and OvervodkaGameMode.bDisableLastTeamAutoEnd then return end

    local ConnectedTeams = OvervodkaGameMode:GetSortedValidActiveTeams()

    if #ConnectedTeams == 1 then
        OvervodkaGameMode:EndGame( ConnectedTeams[#ConnectedTeams].teamID )
    end
end

function Server:UpdatePlayerNetTable(PlayerID)
    if not self.Players[PlayerID] then return end

    CustomNetTables:SetTableValue("players", "player_"..PlayerID, self.Players[PlayerID].ServerData)
    CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_special_info", {is_admin = self.Players[PlayerID].is_admin})
    if self.Players[PlayerID].is_admin == true then
        self.Players[PlayerID].title_status = false
        CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_title_status", {status = self.Players[PlayerID].title_status})
    end

    CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_steamid", {steamid=PlayerResource:GetSteamAccountID(PlayerID)})
end

function Server:SwitchTitleStatus(PlayerID)
    if not self.Players[PlayerID] then return end

    self.Players[PlayerID].title_status = not self.Players[PlayerID].title_status

    CustomNetTables:SetTableValue("players", "player_"..PlayerID.."_title_status", {status = self.Players[PlayerID].title_status})
end

function Server:OnAttemptGetLeaderboardInfo(event)
    local SteamIDs = {}
    for PlayerID, Data in pairs(self.Players) do
        local SteamID = PlayerResource:GetSteamAccountID(PlayerID)
        table.insert(SteamIDs, SteamID)
    end
    self:SendRequest(SERVER_URL.."get_leaderboard_info", {category = event.category, players = SteamIDs}, function(ResultData)
        if not ResultData then return end
        CustomNetTables:SetTableValue('globals', "leaderboard_category_"..event.category, ResultData)

        CustomGameEventManager:Send_ServerToAllClients("server_leaderboard_update", {category = event.category})
    end, true)
end

function Server:OnAttemptGetProfileStats(event)
    local steamid = event and event.steamid
    if not steamid then
        local pid = event and event.PlayerID or 0
        steamid = PlayerResource:GetSteamAccountID(pid)
    end
    if not steamid then return end

    self:SendRequest(
        SERVER_URL.."get_player_profile_stats",
        { SteamID = steamid },
        function(ResultData)
            CustomNetTables:SetTableValue("globals", "profile_"..tostring(steamid), ResultData or {})
            if event and event.PlayerID ~= nil then
                CustomGameEventManager:Send_ServerToPlayer(
                    PlayerResource:GetPlayer(event.PlayerID),
                    "server_profile_update",
                    { steamid = steamid }
                )
            else
                CustomGameEventManager:Send_ServerToAllClients("server_profile_update", { steamid = steamid })
            end
        end,
        true
    )
end


function Server:RecordChatWheelChanges(PlayerID, LineID, ItemID)
    local SteamID = PlayerResource:GetSteamAccountID(PlayerID)
    self:SendRequest(SERVER_URL.."chat_wheel_changed", {SteamID = SteamID, LineID = LineID, ItemID = ItemID}, nil, true)
end

function Server:CreatePostRequest(url, data)
    local request = CreateHTTPRequestScriptVM("POST", url)
    if not request then
        if not self.httpUnavailable then
            cprint("[Server] Dota could not create an HTTP request.")
        end
        self.httpUnavailable = true
        return nil, { status = 0, error = "Server unavailable", request_unavailable = true }
    end

    self.httpUnavailable = false
    local payload = data or {}
    payload.GameKey = SERVER_KEY
    request:SetHTTPRequestAbsoluteTimeoutMS(SERVER_ONE_TRY_WAIT_TIME)
    request:SetHTTPRequestGetOrPostParameter("data", json.encode(payload))
    return request
end

function Server:SendRequest(url, data, callback, debugEnabled, attempt)
    if GameRules:IsCheatMode() and not IsInToolsMode() then
        if callback then callback(nil) end
        return
    end

    local current_attempt = attempt and attempt or 1

    local request = self:CreatePostRequest(url, data)
    if not request then
        if callback then callback(nil) end
        return
    end

    ifprint('Sending request to URL='..url..' attempt='..current_attempt, debugEnabled)
    request:Send(function(Result)
        Result = Result or {}
        local decoded, ResultData = pcall(json.decode, Result.Body or "")
        if not decoded or type(ResultData) ~= "table" then ResultData = nil end
        if Result.StatusCode ~= 200 or not ResultData then
            ifprint("Request error! Status code " .. tostring(Result.StatusCode) .. ". Trying next attempt", debugEnabled)
            if ResultData and ResultData.dontTry == 1 then
                if callback then callback(nil) end
                return
            end
            current_attempt = current_attempt + 1
            if current_attempt <= SERVER_MAX_ATTEMPTS then
                self.ThinkerEnt:SetThink(function()
                    self:SendRequest(
                        url,
                        data,
                        callback,
                        debugEnabled,
                        current_attempt
                    )
                    return -1
                end, self, DoUniqueString("Attempt"), SERVER_ATTEMPT_INTERVAL)
            elseif callback then
                callback(nil)
            end
            return
        end
        ifprint("Request was returned completely!", debugEnabled)
        if callback then
            ifprint("Trying to call callback", debugEnabled)
            callback(ResultData)
        end
    end)
end

function Server:IsPlayerSubscribed(PlayerID)
    if not self.Players[PlayerID] then return false end
    return self.Players[PlayerID].ServerData.active == true
end

function ifprint(sText, bEnabled)
    if bEnabled then
        cprint("[Server] "..sText)
    end
end

if not Server.bStarted then Server:Init() end
