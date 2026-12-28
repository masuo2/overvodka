if Store == nil then
    Store = {}
end

Store.Items = {
    skin_1 = { id = "skin_1", name = "#Store_Item_skin_1_name", type = "skins", price = 200, rarity = "common", image = "file://{images}/custom_game/store/skins/skin_1.png", hero = "npc_dota_hero_ursa", modifier = "modifier_overvodka_store_skin_1" },
    skin_2 = { id = "skin_2", name = "#Store_Item_skin_2_name", type = "skins", price = 200, rarity = "common", image = "file://{images}/custom_game/store/skins/skin_2.png", hero = "npc_dota_hero_ancient_apparition", modifier = "modifier_overvodka_store_skin_2" },
    skin_3 = { id = "skin_3", name = "#Store_Item_skin_3_name", type = "skins", price = 300, rarity = "rare", image = "file://{images}/custom_game/store/skins/skin_3.png", hero = "npc_dota_hero_axe", modifier = "modifier_overvodka_store_skin_3" },
    skin_4 = { id = "skin_4", name = "#Store_Item_skin_4_name", type = "skins", price = 400, rarity = "epic", image = "file://{images}/custom_game/store/skins/skin_4.png", hero = "npc_dota_hero_ogre_magi", modifier = "modifier_overvodka_store_skin_4" },
    skin_5 = { id = "skin_5", name = "#Store_Item_skin_5_name", type = "skins", price = 250, rarity = "epic", image = "file://{images}/custom_game/store/skins/skin_5.png", hero = "npc_dota_hero_brewmaster", modifier = "modifier_overvodka_store_skin_5" },
    skin_6 = { id = "skin_6", name = "#Store_Item_skin_6_name", type = "skins", price = 700, rarity = "champion", image = "file://{images}/custom_game/store/skins/skin_6.png", hero = "npc_dota_hero_spirit_breaker", modifier = "modifier_overvodka_store_skin_6" },
    sans_arcana = { id = "sans_arcana", name = "#Store_Item_sans_arcana", type = "skins", price = 0, rarity = "prime", prime_only = true, image = "file://{images}/custom_game/store/skins/sans_arcana.png", hero = "npc_dota_hero_morphling", modifier = "modifier_sans_arcana" },
    pantera_arcana = { id = "pantera_arcana", name = "#Store_Item_pantera_arcana", type = "skins", price = 5000, rarity = "prime", image = "file://{images}/custom_game/store/skins/skin_pantera.png", hero = "npc_dota_hero_beastmaster", modifier = "modifier_pantera_arcana" },
    skin_15 = { id = "skin_15", name = "#Store_Item_skin_15_name", type = "skins", price = 450, image = "file://{images}/custom_game/store/skins/skin_15.png", hero = "npc_dota_hero_morphling", modifier = "modifier_overvodka_store_skin_15" },
    invincible_arcana = { id = "invincible_arcana", name = "#Store_Item_invincible_arcana", type = "skins", price = 0, rarity = "prime", prime_only = true, image = "file://{images}/custom_game/store/skins/invincible_arcana.png", hero = "npc_dota_hero_void_spirit", modifier = "modifier_invincible_arcana" },
    skin_7 = { id = "skin_7", name = "#Store_Item_skin_7_name", type = "skins", price = 550, rarity = "legendary", image = "file://{images}/custom_game/store/skins/skin_7.png", hero = "npc_dota_hero_mars", modifier = "modifier_overvodka_store_skin_7" },
    skin_8 = { id = "skin_8", name = "#Store_Item_skin_8_name", type = "skins", price = 700, rarity = "champion", image = "file://{images}/custom_game/store/skins/skin_8.png", hero = "npc_dota_hero_hoodwink", modifier = "modifier_overvodka_store_skin_8" },
    skin_9 = { id = "skin_9", name = "#Store_Item_skin_9_name", type = "skins", price = 450, rarity = "epic", image = "file://{images}/custom_game/store/skins/skin_9.png", hero = "npc_dota_hero_earthshaker", modifier = "modifier_overvodka_store_skin_9" },
    skin_10 = { id = "skin_10", name = "#Store_Item_skin_10_name", type = "skins", price = 450, rarity = "epic", image = "file://{images}/custom_game/store/skins/skin_10.png", hero = "npc_dota_hero_bloodseeker", modifier = "modifier_overvodka_store_skin_10" },
    skin_11 = { id = "skin_11", name = "#Store_Item_skin_11_name", type = "skins", price = 0, rarity = "prime", prime_only = true, image = "file://{images}/custom_game/store/skins/skin_11.png", hero = "npc_dota_hero_axe", modifier = "modifier_overvodka_store_skin_11" },
    skin_14 = { id = "skin_14", name = "#Store_Item_skin_14_name", type = "skins", price = 0, rarity = "prime", prime_only = true, image = "file://{images}/custom_game/store/skins/skin_14.png", hero = "npc_dota_hero_bounty_hunter", modifier = "modifier_overvodka_store_skin_14" },
    skin_12 = { id = "skin_12", name = "#Store_Item_skin_12_name", type = "skins", price = 300, rarity = "rare", image = "file://{images}/custom_game/store/skins/skin_12.png", hero = "npc_dota_hero_warlock", modifier = "modifier_overvodka_store_skin_12" },
    skin_13 = { id = "skin_13", name = "#Store_Item_skin_13_name", type = "skins", price = 200, rarity = "common", image = "file://{images}/custom_game/store/skins/skin_13.png", hero = "npc_dota_hero_void_spirit", modifier = "modifier_overvodka_store_skin_13" },
    effect_1 = { id = "effect_1", name = "#Store_Item_effect_1_name", type = "effects", price = 100, image = "file://{images}/custom_game/store/effects/effect_1.png", modifier = "modifier_overvodka_store_effect_1" },
    effect_2 = { id = "effect_2", name = "#Store_Item_effect_2_name", type = "effects", price = 200, image = "file://{images}/custom_game/store/effects/effect_2.png", modifier = "modifier_overvodka_store_effect_2" },
    effect_3 = { id = "effect_3", name = "#Store_Item_effect_3_name", type = "effects", price = 250, image = "file://{images}/custom_game/store/effects/effect_3.png", modifier = "modifier_overvodka_store_effect_3" },
    effect_4 = { id = "effect_4", name = "#Store_Item_effect_4_name", type = "effects", price = 0, image = "file://{images}/custom_game/store/effects/effect_4.png", modifier = "modifier_overvodka_store_effect_4" },
    pet_1 = { id = "pet_1", name = "#Store_Item_pet_1_name", type = "pets", price = 175, image = "file://{images}/custom_game/store/pets/pet_1.png", modifier = "modifier_overvodka_store_pet_1" },
    pet_2 = { id = "pet_2", name = "#Store_Item_pet_2_name", type = "pets", price = 175, image = "file://{images}/custom_game/store/pets/pet_2.png", modifier = "modifier_overvodka_store_pet_2" },
    pet_3 = { id = "pet_3", name = "#Store_Item_pet_3_name", type = "pets", price = 225, image = "file://{images}/custom_game/store/pets/pet_3.png", modifier = "modifier_overvodka_store_pet_3" },
    pet_4 = { id = "pet_4", name = "#Store_Item_pet_4_name", type = "pets", price = 225, image = "file://{images}/custom_game/store/pets/pet_4.png", modifier = "modifier_overvodka_store_pet_4" },
    pet_5 = { id = "pet_5", name = "#Store_Item_pet_5_name", type = "pets", price = 200, image = "file://{images}/custom_game/store/pets/pet_5.png", modifier = "modifier_overvodka_store_pet_5" },
    pet_6 = { id = "pet_6", name = "#Store_Item_pet_6_name", type = "pets", price = 225, image = "file://{images}/custom_game/store/pets/pet_6.png", modifier = "modifier_overvodka_store_pet_6" },
    pet_7 = { id = "pet_7", name = "#Store_Item_pet_7_name", type = "pets", price = 225, image = "file://{images}/custom_game/store/pets/pet_7.png", modifier = "modifier_overvodka_store_pet_7" },
    pet_8 = { id = "pet_8", name = "#Store_Item_pet_8_name", type = "pets", price = 225, image = "file://{images}/custom_game/store/pets/pet_8.png", modifier = "modifier_overvodka_store_pet_8" },
    pet_9 = { id = "pet_9", name = "#Store_Item_pet_9_name", type = "pets", price = 250, image = "file://{images}/custom_game/store/pets/pet_9.png", modifier = "modifier_overvodka_store_pet_9" },
    prime_day = { id = "prime_day", name = "#Store_Item_prime_day_name", type = "prime", price = 250, duration = "day", image = "file://{images}/custom_game/store/effects/effect_1.png" },
    prime_week = { id = "prime_week", name = "#Store_Item_prime_week_name", type = "prime", price = 700, duration = "week", image = "file://{images}/custom_game/store/effects/effect_1.png" }
}

Store.HeroPickSounds = {
    npc_dota_hero_morphling = { base = "sans_start", special = "sans_arcana_start", skin = "sans_arcana", error_skin = "sans_error_start" },
    npc_dota_hero_bounty_hunter = { base = "mell_start", special = "mell_start_arcana", skin = "skin_14" },
    npc_dota_hero_beastmaster = { base = "epstein_start", special = "pantera_start", skin = "pantera_arcana" },
}

Store.DONATION_POLL_INTERVAL = 10
Store.ValidSkinRarities = {
    common = true,
    rare = true,
    epic = true,
    legendary = true,
    champion = true,
    prime = true
}

function Store:Init()
    if self.isInitialized then return end
    self.isInitialized = true
    
    self.playerData = {}
    self.playerPets = {}
    self.toolsSansSelection = {}
    self.caseOpeningByPlayerID = {}
    self.donationCursor = nil
    self.donationPollPending = false
    self.donationRefreshOnPoll = {}
    self:PublishStoreItems()
    ListenToGameEvent("player_connect_full", Dynamic_Wrap(self, "OnPlayerConnectFull"), self)
    ListenToGameEvent("npc_spawned", Dynamic_Wrap(self, "OnNPCSpawned"), self)
    ListenToGameEvent("player_disconnect", Dynamic_Wrap(self, "OnPlayerDisconnect"), self)
    CustomGameEventManager:RegisterListener("store_buy_item", function(_, event) self:OnBuyItem(event) end)
    CustomGameEventManager:RegisterListener("store_equip_item", function(_, event) self:OnEquipItem(event) end)
    CustomGameEventManager:RegisterListener("store_unequip_item", function(_, event) self:OnUnequipItem(event) end)
    CustomGameEventManager:RegisterListener("hero_skin_switcher_preview_sound", function(_, event) self:OnHeroSkinSwitcherPreviewSound(event) end)
    CustomGameEventManager:RegisterListener("cases_request_info", function(_, event) self:OnCasesRequestInfo(event) end)
    CustomGameEventManager:RegisterListener("cases_open_case", function(_, event) self:OnCasesOpenCase(event) end)
    CustomGameEventManager:RegisterListener("daily_roulette_request_status", function(_, event) self:OnDailyRouletteRequestStatus(event) end)
    Timers:CreateTimer(self.DONATION_POLL_INTERVAL, function()
        self:PollDonationUpdates()
        return self.DONATION_POLL_INTERVAL
    end)
    print("[Store] Initialized successfully.")
end

function Store:OnNPCSpawned(event)
    if not event.entindex then return end
    local npc = EntIndexToHScript(event.entindex)
    if npc:IsHero() and not DebugPanel:IsDummy(npc) then
        local playerID = npc:GetPlayerOwnerID()
        if playerID >= 0 then
            Timers:CreateTimer(FrameTime(), function()
                if npc and not npc:IsNull() then
                    self:ApplyEquippedEffect(playerID, npc)
                    self:ApplyEquippedSkin(playerID, npc)
                    if not npc:IsIllusion() then
                        self:ApplyEquippedPet(playerID, npc)
                    end
                end
            end)
        end
    end
end

function Store:OnPlayerConnectFull(event)
    local playerID = event.PlayerID
    if playerID >= 0 then
        self:FetchPlayerData(playerID)
        self.donationRefreshOnPoll[playerID] = tostring(PlayerResource:GetSteamAccountID(playerID))
        self:FetchDailyRouletteStatus(playerID)
    end
end

function Store:GetConnectedDonationPlayers()
    local steamIDs = {}
    local playerIDsBySteamID = {}
    for playerID = 0, DOTA_MAX_TEAM_PLAYERS - 1 do
        if PlayerResource:IsValidPlayerID(playerID)
            and PlayerResource:GetConnectionState(playerID) == DOTA_CONNECTION_STATE_CONNECTED then
            local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))
            if steamID ~= "0" then
                table.insert(steamIDs, steamID)
                playerIDsBySteamID[steamID] = playerID
            end
        end
    end
    return steamIDs, playerIDsBySteamID
end

function Store:PollDonationUpdates()
    if self.donationPollPending then return end

    local steamIDs, playerIDsBySteamID = self:GetConnectedDonationPlayers()
    if #steamIDs == 0 then return end

    local payload = { SteamIDs = steamIDs }
    if self.donationCursor ~= nil then
        payload.after_purchase_id = self.donationCursor
    end

    self.donationPollPending = true
    self:SendRequest(
        SERVER_URL .. "get_donation_updates",
        payload,
        function(err, body)
            self.donationPollPending = false
            if err or not body or not body.success then return end

            local cursor = tonumber(body.cursor)
            if cursor then
                self.donationCursor = cursor
            end

            local playersToRefresh = {}
            local primePlayers = {}
            for _, update in ipairs(body.updates or {}) do
                local steamID = tostring(update.steamid or "0")
                local playerID = playerIDsBySteamID[steamID]
                local amount = tonumber(update.grant_amount) or 0
                if playerID and tostring(PlayerResource:GetSteamAccountID(playerID)) == steamID and amount > 0 then
                    if update.product_type == "coins" then
                        playersToRefresh[playerID] = true
                        self:PushDonationNotification(playerID, "donation_coins", amount)
                    elseif update.product_type == "prime" then
                        playersToRefresh[playerID] = true
                        primePlayers[playerID] = true
                        self:PushDonationNotification(playerID, "donation_prime", amount)
                    end
                end
            end

            -- Refresh players who connected during a poll after the shared cursor is established.
            for playerID, expectedSteamID in pairs(self.donationRefreshOnPoll) do
                if tostring(PlayerResource:GetSteamAccountID(playerID)) == expectedSteamID then
                    playersToRefresh[playerID] = true
                end
                self.donationRefreshOnPoll[playerID] = nil
            end

            for playerID, _ in pairs(playersToRefresh) do
                self:FetchPlayerData(playerID)
            end
            if Server and Server.RefreshPlayerProfile then
                for playerID, _ in pairs(primePlayers) do
                    Server:RefreshPlayerProfile(playerID)
                end
            end
        end
    )
end

function Store:PushDonationNotification(playerID, kind, amount)
    if not OvervodkaGameMode or not OvervodkaGameMode.PushZhenyaNotification then return end
    OvervodkaGameMode:PushZhenyaNotification(playerID, {
        kind = kind,
        amount = amount,
    })
end

function Store:ApplySkinRarities(skinRarities)
    if type(skinRarities) ~= "table" then return end

    for itemID, rarity in pairs(skinRarities) do
        local item = self.Items[tostring(itemID)]
        if item and item.type == "skins" and self.ValidSkinRarities[rarity] then
            item.rarity = rarity
        end
    end

    self:PublishStoreItems()
end

local function IsSansSkin(itemID)
    return itemID == "sans_arcana" or itemID == "skin_15"
end

local function CanTestSansSkins(playerID)
    return IsInToolsMode() and DebugPanel:IsDeveloper(playerID)
end

-- Temporarily hide Error Sans from live players until the skin is ready.
local function IsHiddenStoreItemForPlayer(itemID, playerID)
    return itemID == "skin_15" and not CanTestSansSkins(playerID)
end

function Store:PublishStoreItems()
    if IsInToolsMode() then
        CustomNetTables:SetTableValue("store", "items", self.Items)
        return
    end

    local visibleItems = {}
    for id, item in pairs(self.Items) do
        if id ~= "skin_15" then
            visibleItems[id] = item
        end
    end
    CustomNetTables:SetTableValue("store", "items", visibleItems)
end

local function GrantToolsSansSkins(data)
    data.inventory.sans_arcana = true
    data.inventory.skin_15 = true
    data.tools_sans_skins = 1
end

function Store:FetchPlayerData(playerID)
    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))
    if steamID == "0" then return end

    local toolsSans = CanTestSansSkins(playerID)
    if toolsSans then
        local data = self.playerData[playerID] or { coins = 0, inventory = {}, prime_claims = {} }
        GrantToolsSansSkins(data)
        self.playerData[playerID] = data
        CustomNetTables:SetTableValue("player_data", steamID, data)
    end

    self:SendRequest(
        SERVER_URL .. "get_store_info",
        { SteamID = steamID },
        function(err, body)
            if err or not body or not body.success then return end

            self:ApplySkinRarities(body.skin_rarities)

            self.playerData[playerID] = {
                coins = body.coins or 0,
                inventory = self:ArrayToSet(body.inventory or {}),
                equipped_effect = body.equipped_effect,
                equipped_skin = body.equipped_skin,
                equipped_pet = body.equipped_pet,
                prime_claims = body.prime_claims or {}
            }

            if toolsSans then
                local data = self.playerData[playerID]
                GrantToolsSansSkins(data)
                local selection = self.toolsSansSelection[playerID]
                if selection ~= nil then
                    data.equipped_skin = selection or nil
                end
            else
                local data = self.playerData[playerID]
                data.inventory.skin_15 = nil
                if data.equipped_skin == "skin_15" then
                    data.equipped_skin = nil
                end
            end

            CustomNetTables:SetTableValue("player_data", steamID, self.playerData[playerID])
            local hero = PlayerResource:GetSelectedHeroEntity(playerID)
            if hero then
                self:ApplyEquippedEffect(playerID, hero)
                self:ApplyEquippedSkin(playerID, hero)
                self:ApplyEquippedPet(playerID, hero)
            end
        end
    )
end

function Store:FetchDailyRouletteStatus(playerID)
    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))
    if steamID == "0" then return end

    self:SendRequest(
        SERVER_URL .. "get_daily_roulette_status",
        { SteamID = steamID },
        function(err, body)
            if err or not body or not body.success then
                if not (err and err.request_unavailable) then
                    print("[Store] get_daily_roulette_status error:", err and err.error or "unknown")
                end
                return
            end

            CustomNetTables:SetTableValue("daily_roulette", steamID, body)
        end
    )
end

function Store:OnDailyRouletteRequestStatus(event)
    local playerID = event.PlayerID
    if not playerID or playerID < 0 then return end
    self:FetchDailyRouletteStatus(playerID)
end

function Store:SendSkinSelectionResponse(event, success)
    local requestID = tonumber(event.request_id)
    local player = requestID and PlayerResource:GetPlayer(event.PlayerID)
    if player then
        CustomGameEventManager:Send_ServerToPlayer(player, "store_skin_selection_response", {
            request_id = requestID, success = success and 1 or 0
        })
    end
end

function Store:OnEquipItem(event)
    local playerID = event.PlayerID
    local itemID = event.item_id
    local item = self.Items[itemID]
    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))
    local function respond(success) self:SendSkinSelectionResponse(event, success) end
    if not item or steamID == "0" or IsHiddenStoreItemForPlayer(itemID, playerID) then return respond(false) end

    self.skinRequests = self.skinRequests or {}
    local isSkin = item.type == "skins"
    if isSkin and self.skinRequests[playerID] then return respond(false) end
    
    local hero = PlayerResource:GetSelectedHeroEntity(playerID)
    local selectedHeroName = hero and hero:GetUnitName() or PlayerResource:GetSelectedHeroName(playerID)
    if item.type == "skins" and selectedHeroName and selectedHeroName ~= "" and selectedHeroName ~= item.hero then
        SendErrorToPlayer(playerID, "#Store_NotYourHero", "UUI_SOUNDS.NoGold")
        return respond(false)
    end

    local toolsSkin = IsSansSkin(itemID) and CanTestSansSkins(playerID)
    if item.prime_only and not toolsSkin and not Server:IsPlayerSubscribed(playerID) then
        SendErrorToPlayer(playerID, "#DOTA_Tooltip_overvodka_prime_notice", "UUI_SOUNDS.NoGold")
        return respond(false)
    end

    if item.prime_only or toolsSkin then
        self.playerData[playerID] = self.playerData[playerID] or {
            coins = 0,
            inventory = {},
            equipped_effect = nil,
            equipped_skin = nil,
            equipped_pet = nil,
            prime_claims = {}
        }

        if item.type == "effects" then
            self.playerData[playerID].equipped_effect = itemID
            self:ApplyEquippedEffect(playerID)
        elseif item.type == "skins" then
            if toolsSkin then
                GrantToolsSansSkins(self.playerData[playerID])
                self.toolsSansSelection[playerID] = itemID
            end
            self.playerData[playerID].equipped_skin = itemID
            self:ApplyEquippedSkin(playerID)
            self:UpdateSansPickMusic(playerID)
        elseif item.type == "pets" then
            self.playerData[playerID].equipped_pet = itemID
            self:ApplyEquippedPet(playerID)
        end

        CustomNetTables:SetTableValue("player_data", steamID, self.playerData[playerID])
        return respond(true)
    end
    if not self.playerData[playerID] then return respond(false) end
    if isSkin then self.skinRequests[playerID] = true end
    self:SendRequest(
        SERVER_URL .. "equip_item",
        { SteamID = steamID, item_id = itemID, item_type = item.type },
        function(err, body)
            if isSkin then self.skinRequests[playerID] = nil end
            if err or not body or not body.success or not self.playerData[playerID] then return respond(false) end

            if item.type == "effects" then
                self.playerData[playerID].equipped_effect = itemID
                self:ApplyEquippedEffect(playerID)
            elseif item.type == "skins" then
                self.toolsSansSelection[playerID] = nil
                self.playerData[playerID].equipped_skin = itemID
                self:ApplyEquippedSkin(playerID)
                self:UpdateSansPickMusic(playerID)
            elseif item.type == "pets" then
                self.playerData[playerID].equipped_pet = itemID
                self:ApplyEquippedPet(playerID)
            end
            
            CustomNetTables:SetTableValue("player_data", steamID, self.playerData[playerID])
            respond(true)
        end
    )
end


function Store:OnUnequipItem(event)
    local playerID = event.PlayerID
    local itemType = event.item_type
    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))

    local function respond(success) self:SendSkinSelectionResponse(event, success) end
    if not itemType or steamID == "0" or not self.playerData[playerID] then return respond(false) end

    self.skinRequests = self.skinRequests or {}
    local isSkin = itemType == "skins"
    if isSkin and self.skinRequests[playerID] then return respond(false) end

    local equippedSkinID = self.playerData[playerID] and self.playerData[playerID].equipped_skin
    local equippedEffectID = self.playerData[playerID] and self.playerData[playerID].equipped_effect
    local equippedPetID = self.playerData[playerID] and self.playerData[playerID].equipped_pet
    local equippedItemID = itemType == "skins" and equippedSkinID or itemType == "effects" and equippedEffectID or itemType == "pets" and equippedPetID or nil
    local equippedItem = equippedItemID and self.Items[equippedItemID] or nil

    local toolsSkin = isSkin and IsSansSkin(equippedSkinID) and CanTestSansSkins(playerID)
    if toolsSkin or (equippedItem and equippedItem.prime_only) then
        if itemType == "effects" then
            self.playerData[playerID].equipped_effect = nil
            self:ApplyEquippedEffect(playerID)
        elseif itemType == "skins" then
            if toolsSkin then self.toolsSansSelection[playerID] = false end
            self.playerData[playerID].equipped_skin = nil
            self:ApplyEquippedSkin(playerID)
            self:UpdateSansPickMusic(playerID)
        elseif itemType == "pets" then
            self.playerData[playerID].equipped_pet = nil
            self:ApplyEquippedPet(playerID)
        end

        CustomNetTables:SetTableValue("player_data", steamID, self.playerData[playerID])
        return respond(true)
    end

    if isSkin then self.skinRequests[playerID] = true end
    self:SendRequest(
        SERVER_URL .. "unequip_item",
        { SteamID = steamID, item_type = itemType },
        function(err, body)
            if isSkin then self.skinRequests[playerID] = nil end
            if err or not body or not body.success or not self.playerData[playerID] then return respond(false) end

            if body.unequipped_type == "effects" then
                self.playerData[playerID].equipped_effect = nil
                self:ApplyEquippedEffect(playerID)
            elseif body.unequipped_type == "skins" then
                self.toolsSansSelection[playerID] = nil
                self.playerData[playerID].equipped_skin = nil
                self:ApplyEquippedSkin(playerID)
                self:UpdateSansPickMusic(playerID)
            elseif body.unequipped_type == "pets" then
                self.playerData[playerID].equipped_pet = nil
                self:ApplyEquippedPet(playerID)
            end
            
            CustomNetTables:SetTableValue("player_data", steamID, self.playerData[playerID])
            respond(true)
        end
    )
end

function Store:GetHeroPickSoundName(heroName, equippedSkin, previewSpecialSkin)
    local sounds = self.HeroPickSounds[heroName]
    if not sounds then return nil end

    if equippedSkin == "skin_15" and sounds.error_skin then return sounds.error_skin end

    local useSpecial = previewSpecialSkin
    if useSpecial == nil then
        useSpecial = equippedSkin == sounds.skin
    end
    return useSpecial and sounds.special or sounds.base
end

function Store:UpdateSansPickMusic(playerID)
    local player = PlayerResource:GetPlayer(playerID)
    if not player then return end

    local hero = PlayerResource:GetSelectedHeroEntity(playerID)
    local heroName = nil
    if hero and not hero:IsNull() then
        heroName = hero:GetUnitName()
    else
        heroName = PlayerResource:GetSelectedHeroName(playerID)
    end

    local equippedSkin = self.playerData[playerID] and self.playerData[playerID].equipped_skin
    local soundName = self:GetHeroPickSoundName(heroName, equippedSkin)

    if not soundName then
        return
    end

    CustomGameEventManager:Send_ServerToPlayer(player, "sans_pick_music_start", {
        sound_name = soundName
    })
end

function Store:OnHeroSkinSwitcherPreviewSound(event)
    local playerID = event.PlayerID
    local player = PlayerResource:GetPlayer(playerID)
    if not player then
        return
    end

    local heroName = event.hero_name
    local previewSpecialSkin = tonumber(event.preview_special_skin or 0) == 1
    local previewSkinID = event.preview_skin_id
    if IsHiddenStoreItemForPlayer(previewSkinID, playerID) then
        previewSkinID = nil
    end
    local soundName = self:GetHeroPickSoundName(heroName, previewSkinID, previewSpecialSkin)

    if not soundName then
        return
    end

    CustomGameEventManager:Send_ServerToPlayer(player, "sans_pick_music_start", {
        sound_name = soundName
    })
end

function Store:ApplyEquippedEffect(playerID, unit)
    local hero = unit or PlayerResource:GetSelectedHeroEntity(playerID)
    if not hero or hero:IsNull() then return end
    if not hero:IsHero() then return end
    for id, itemData in pairs(self.Items) do
        if itemData.type == "effects" then
            local modifierName = itemData.modifier
            if hero:HasModifier(modifierName) then
                hero:RemoveModifierByName(modifierName)
            end
        end
    end
    
    local equippedID = self.playerData[playerID] and self.playerData[playerID].equipped_effect
    if equippedID and self.Items[equippedID] and self.Items[equippedID].modifier then
        local modifierName = self.Items[equippedID].modifier
        hero:AddNewModifier(hero, nil, modifierName, {})
    end
end

function Store:ApplyEquippedSkin(playerID, unit)
    local hero = unit or PlayerResource:GetSelectedHeroEntity(playerID)
    if not hero or hero:IsNull() then return end
    if not hero:IsHero() then return end

    local targets = { hero }
    if not unit then
        for _, candidate in pairs(HeroList:GetAllHeroes()) do
            if candidate ~= hero and candidate:GetPlayerOwnerID() == playerID and candidate:GetUnitName() == hero:GetUnitName() then
                targets[#targets + 1] = candidate
            end
        end
    end

    local equippedID = self.playerData[playerID] and self.playerData[playerID].equipped_skin
    if IsHiddenStoreItemForPlayer(equippedID, playerID) then
        equippedID = nil
    end
    for _, target in ipairs(targets) do
        for _, itemData in pairs(self.Items) do
            if itemData.type == "skins" and target:HasModifier(itemData.modifier) then
                target:RemoveModifierByName(itemData.modifier)
            end
        end

        local skinItem = equippedID and self.Items[equippedID] or nil
        if skinItem and skinItem.modifier and target:GetUnitName() == skinItem.hero then
            target:AddNewModifier(target, nil, skinItem.modifier, {})
        end
        if OvervodkaFacets and OvervodkaFacets.ApplySkinAbilityProfile then
            OvervodkaFacets:ApplySkinAbilityProfile(target, equippedID)
        end
    end
end

function Store:ApplyEquippedPet(playerID, unit)
    local hero = unit or PlayerResource:GetSelectedHeroEntity(playerID)
    if not hero or hero:IsNull() then return end
    if not hero:IsHero() then return end
    if self.playerPets[playerID] and IsValidEntity(self.playerPets[playerID]) then
        self.playerPets[playerID]:RemoveSelf()
        self.playerPets[playerID] = nil
    end
    local equippedID = self.playerData[playerID] and self.playerData[playerID].equipped_pet
    if equippedID and self.Items[equippedID] and self.Items[equippedID].modifier then
        local modifierName = self.Items[equippedID].modifier
        local pet = CreateUnitByName("npc_overvodka_pet", hero:GetAbsOrigin() + RandomVector(RandomFloat(0,100)), true, hero, nil, hero:GetTeamNumber())
        pet:SetOwner(hero)
        pet:AddNewModifier(pet, nil, "modifier_overvodka_pet", {})
        pet:AddNewModifier(pet, nil, modifierName, {})
        self.playerPets[playerID] = pet
    end
end

function Store:OnBuyItem(event)
    local playerID = event.PlayerID
    local itemID = event.item_id
    local item = self.Items[itemID]
    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))

    if not item or steamID == "0" or IsHiddenStoreItemForPlayer(itemID, playerID) then return end

    if item.prime_only then
        return
    end

    if self.playerData[playerID] and self.playerData[playerID].coins < item.price then
        CustomGameEventManager:Send_ServerToPlayer(PlayerResource:GetPlayer(playerID), "store_buy_response", { success = false, error = "Not enough coins", item_id = itemID })
        return
    end

    local endpoint
    local payload
    
    if item.type == "prime" then
        endpoint = SERVER_URL .. "buy_prime"
        payload = { SteamID = steamID, price = item.price, duration = item.duration }
    else
        endpoint = SERVER_URL .. "buy_item"
        payload = { SteamID = steamID, item_id = itemID }
    end

    self:SendRequest(endpoint, payload, function(err, body)
        local player = PlayerResource:GetPlayer(playerID)
        if not player then return end

        if err or not (body and body.success) then
            local errorMsg = (body and body.error) or (err and err.error) or "Server error"
            CustomGameEventManager:Send_ServerToPlayer(player, "store_buy_response", { success = false, error = errorMsg, item_id = itemID })
            return
        end
        if Server and Server.RefreshPlayerProfile then
            Server:RefreshPlayerProfile(playerID)
        end
        self:FetchPlayerData(playerID)
        CustomGameEventManager:Send_ServerToPlayer(player, "store_buy_response", { success = true, new_balance = body.new_balance, item_id = itemID })
    end)
end

function Store:ArrayToSet(arr)
    local set = {}
    for _, v in ipairs(arr) do
        set[v] = true
    end
    return set
end

function Store:SendRequest(url, data, callback, debugEnabled, attempt)
    attempt = attempt or 1
    debugEnabled = debugEnabled or false
    
    local function ifprint(msg)
        if debugEnabled then
            print("[Store] " .. msg)
        end
    end

    local request, err = Server:CreatePostRequest(url, data)
    if not request then
        if callback then callback(err, nil) end
        return
    end

    ifprint('Sending request to: '..url..' (attempt '..attempt..')')
    request:Send(function(Result)
        Result = Result or {}
        local status = tonumber(Result.StatusCode) or 0

        if status ~= 200 then
            ifprint("HTTP error: "..tostring(status).." body: "..tostring(Result.Body))

            local parsedBody = nil
            local ok, decoded = pcall(json.decode, Result.Body or "")
            if ok and type(decoded) == "table" then
                parsedBody = decoded
            end

            local errTable = {
                status = status,
                body   = Result.Body,
                error  = parsedBody and parsedBody.error or nil,
            }

            if status >= 400 and status < 500 then
                if callback then
                    callback(errTable, parsedBody)
                end
                return
            end

            local nextAttempt = attempt + 1
            if nextAttempt <= SERVER_MAX_ATTEMPTS then
                Timers:CreateTimer(SERVER_ATTEMPT_INTERVAL, function()
                    self:SendRequest(url, data, callback, debugEnabled, nextAttempt)
                end)
            elseif callback then
                callback(errTable, parsedBody)
            end
            return
        end

        local success, ResultData = pcall(json.decode, Result.Body)
        if not success or type(ResultData) ~= "table" then
            ifprint("JSON decode error")
            local nextAttempt = attempt + 1
            if nextAttempt <= SERVER_MAX_ATTEMPTS then
                Timers:CreateTimer(SERVER_ATTEMPT_INTERVAL, function()
                    self:SendRequest(url, data, callback, debugEnabled, nextAttempt)
                end)
            elseif callback then
                callback({error = "JSON decode failed", body = Result.Body}, nil)
            end
            return
        end

        ifprint("Request successful")
        if callback then
            callback(nil, ResultData)
        end
    end)

end

function Store:OnPlayerDisconnect(event)
    local playerID = event.PlayerID
    self.caseOpeningByPlayerID[playerID] = nil
    self.donationRefreshOnPoll[playerID] = nil
    if self.playerPets[playerID] and IsValidEntity(self.playerPets[playerID]) then
        self.playerPets[playerID]:RemoveSelf()
        self.playerPets[playerID] = nil
    end
end

function Store:OnCasesRequestInfo(event)
    local playerID = event.PlayerID
    if not playerID or playerID < 0 then return end

    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))
    if steamID == "0" then return end

    self:SendRequest(
        SERVER_URL .. "get_cases_info",
        { SteamID = steamID },
        function(err, body)
            if err or not body or not body.success then
                print("[Store] get_cases_info error:", err and err.error or "unknown")
                return
            end

            local player = PlayerResource:GetPlayer(playerID)
            if not player then return end

            if body.daily_roulette_status then
                CustomNetTables:SetTableValue("daily_roulette", steamID, body.daily_roulette_status)
            end

            CustomGameEventManager:Send_ServerToPlayer(player, "cases_info", {
                cases = body.cases or {},
                daily_roulette_status = body.daily_roulette_status
            })
        end
    )
end

function Store:OnCasesOpenCase(event)
    local playerID = event.PlayerID
    if not playerID or playerID < 0 then return end

    local case_id = event.case_id
    if not case_id then return end
    if self.caseOpeningByPlayerID[playerID] then return end

    local steamID = tostring(PlayerResource:GetSteamAccountID(playerID))
    if steamID == "0" then return end
    local isDailyRoulette = case_id == "overvodka_daily_roulette"
    local endpoint = isDailyRoulette and "open_daily_roulette" or "open_case"
    local payload = isDailyRoulette and { SteamID = steamID } or { SteamID = steamID, case_id = case_id }
    self.caseOpeningByPlayerID[playerID] = true

    self:SendRequest(
        SERVER_URL .. endpoint,
        payload,
        function(err, body)
            self.caseOpeningByPlayerID[playerID] = nil
            local player = PlayerResource:GetPlayer(playerID)
            if not player then return end

            if err or not body or not body.success then
                if body and body.remaining_seconds then
                    CustomNetTables:SetTableValue("daily_roulette", steamID, {
                        success = false,
                        available = false,
                        remaining_seconds = body.remaining_seconds,
                        cooldown_seconds = body.cooldown_seconds,
                        cooldown_type = body.cooldown_type
                    })
                end

                local errorMsg = (body and body.error) or (err and err.error) or "Server error"
                CustomGameEventManager:Send_ServerToPlayer(player, "cases_open_result", {
                    success = false,
                    error   = errorMsg,
                    remaining_seconds = body and body.remaining_seconds or nil
                })
                return
            end

            if self.playerData[playerID] then
                if body.new_balance ~= nil then
                    self.playerData[playerID].coins = body.new_balance
                end
                if body.inventory then
                    self.playerData[playerID].inventory = self:ArrayToSet(body.inventory)
                end
                CustomNetTables:SetTableValue("player_data", steamID, self.playerData[playerID])
            end

            if body.daily_roulette_status then
                CustomNetTables:SetTableValue("daily_roulette", steamID, body.daily_roulette_status)
            end

            if Server and Server.RefreshPlayerProfile then
                Server:RefreshPlayerProfile(playerID)
            end
            CustomGameEventManager:Send_ServerToPlayer(player, "cases_open_result", {
                success     = true,
                new_balance = body.new_balance,
                case_id     = case_id,
                drop_id     = body.drop_id,
                items       = body.items,
                inventory   = body.inventory,
                duplicate   = body.duplicate,
                compensation = body.compensation,
                daily_roulette_status = body.daily_roulette_status,
            })

            CustomGameEventManager:Send_ServerToAllClients("case_opened_announce", {
                player_id      = playerID,
                case_id        = case_id,
                case_name      = body.case_name,
                drop_id        = body.drop_id,
                drop_item_name = body.drop_item_name
            })
        end
    )
end

Store:Init()
