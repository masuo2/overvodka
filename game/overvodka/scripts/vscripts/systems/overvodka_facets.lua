if OvervodkaFacets == nil then
	OvervodkaFacets = class({})
end

local SUPPORTED_FACETS = {
	["npc_dota_hero_pudge"] = {
		"kachok_facet_trenbolone",
		"kachok_facet_test",
	},
	["npc_dota_hero_phoenix"] = {
		"silvername_facet_1",
		"silvername_facet_2",
		"silvername_facet_3",
	},
	["npc_dota_hero_clinkz"] = {
		"cheater_wallhack_facet",
		"cheater_antiaim_facet",
	},
	["npc_dota_hero_weaver"] = {
		"azazin_facet_e",
		"azazin_facet_q",
	},
	["npc_dota_hero_spirit_breaker"] = {
		"flash_facet_bolt",
		"flash_facet_run",
	},
	["npc_dota_hero_ember_spirit"] = {
		"peacemaker_facet_deagle",
		"peacemaker_facet_magic",
	},
}

local EXPECTED_FACET_COUNT = 13

local SKIN_ABILITY_PROFILES = {
	["npc_dota_hero_beastmaster"] = {
		skin = "pantera_arcana",
		abilities = {
			{ index = 0, base = "epstein_r", skin = "epstein_r_pantera" },
			{ index = 1, base = "epstein_w", skin = "epstein_w_pantera" },
			{ index = 2, base = "epstein_e", skin = "epstein_e_pantera" },
			{ index = 4, base = "epstein_innate", skin = "epstein_innate_pantera", intrinsic = true },
			{ index = 5, base = "epstein_island", skin = "epstein_island_pantera" },
			{ base = "special_bonus_unique_epstein_1", skin = "special_bonus_unique_epstein_1_pantera" },
			{ base = "special_bonus_unique_epstein_2", skin = "special_bonus_unique_epstein_2_pantera" },
			{ base = "special_bonus_unique_epstein_3", skin = "special_bonus_unique_epstein_3_pantera" },
			{ base = "special_bonus_unique_epstein_4", skin = "special_bonus_unique_epstein_4_pantera" },
			{ base = "special_bonus_unique_epstein_5", skin = "special_bonus_unique_epstein_5_pantera" },
			{ base = "special_bonus_unique_epstein_6", skin = "special_bonus_unique_epstein_6_pantera" },
			{ base = "special_bonus_unique_epstein_7", skin = "special_bonus_unique_epstein_7_pantera" },
			{ base = "special_bonus_unique_epstein_8", skin = "special_bonus_unique_epstein_8_pantera" },
		},
	},
}

local function IsTruthy(value)
	local normalized = string.lower(tostring(value or ""))
	return value == true or value == 1 or normalized == "true" or normalized == "1"
end

local function IsValidHandle(handle)
	return handle ~= nil and not handle:IsNull()
end

local function GetKeyValuesRoot(data, rootName)
	if type(data) ~= "table" then
		return {}
	end
	return type(data[rootName]) == "table" and data[rootName] or data
end

local function GetLevelToken(rawValue, level)
	local values = {}
	for token in string.gmatch(tostring(rawValue or ""), "%S+") do
		values[#values + 1] = token
	end
	if #values == 0 then
		return nil
	end
	return values[math.min(math.max(tonumber(level) or 1, 1), #values)]
end

function OvervodkaFacets:Init()
	if self.initialized then
		return
	end
	self.initialized = true
	self.definitions = {}
	self.playerSelections = {}

	local heroes = GetKeyValuesRoot(LoadKeyValues("scripts/npc/npc_heroes_custom.txt"), "DOTAHeroes")
	local abilities = GetKeyValuesRoot(LoadKeyValues("scripts/npc/npc_abilities_custom.txt"), "DOTAAbilities")
	local loadedFacetCount = 0

	for heroName, facetOrder in pairs(SUPPORTED_FACETS) do
		local heroDefinition = self:BuildHeroDefinition(heroName, facetOrder, heroes[heroName], abilities)
		if heroDefinition then
			self.definitions[heroName] = heroDefinition
			loadedFacetCount = loadedFacetCount + #heroDefinition.facets
			self:PublishHeroDefinition(heroName, heroDefinition)
		end
	end

	self.loadedFacetCount = loadedFacetCount
	print(string.format("[OvervodkaFacets] Loaded %d facets for %d heroes", loadedFacetCount, self:CountDefinitions()))
	if loadedFacetCount ~= EXPECTED_FACET_COUNT then
		print(string.format("[OvervodkaFacets] WARNING: expected %d valid facets", EXPECTED_FACET_COUNT))
	end

	CustomGameEventManager:RegisterListener("overvodka_facet_select", function(_, event)
		self:OnFacetSelected(event)
	end)
	FilterManager:AddAbilityTuningValueFilter(self.AbilityTuningValueFilter, self)

	if IsInToolsMode() then
		self:RunSelfCheck(abilities)
	end
end

function OvervodkaFacets:CountDefinitions()
	local count = 0
	for _ in pairs(self.definitions) do
		count = count + 1
	end
	return count
end

function OvervodkaFacets:BuildHeroDefinition(heroName, facetOrder, heroKV, abilitiesKV)
	if type(heroKV) ~= "table" or type(heroKV.Facets) ~= "table" then
		print("[OvervodkaFacets] Missing Facets KV for " .. heroName)
		return nil
	end

	local definition = {
		facets = {},
		byName = {},
		managedIndices = {},
		baseAbilities = {},
		talentAbilities = {},
	}
	local managedIndices = {}
	local talentStart = tonumber(heroKV.AbilityTalentStart) or 10
	for abilityIndex = 0, talentStart - 2 do
		local abilityName = tostring(heroKV["Ability" .. (abilityIndex + 1)] or "")
		if abilityName ~= "" then
			definition.baseAbilities[abilityIndex] = abilityName
		end
	end
	for talentOffset = 0, 7 do
		local abilityName = tostring(heroKV["Ability" .. (talentStart + talentOffset)] or "")
		if abilityName ~= "" then
			definition.talentAbilities[talentOffset] = abilityName
		end
	end

	for _, facetName in ipairs(facetOrder) do
		local facetKV = heroKV.Facets[facetName]
		local facet = self:BuildFacetDefinition(heroName, facetName, facetKV, abilitiesKV)
		if facet then
			definition.facets[#definition.facets + 1] = facet
			definition.byName[facetName] = facet
			for abilityIndex in pairs(facet.abilities) do
				managedIndices[abilityIndex] = true
			end
		end
	end

	if #definition.facets == 0 then
		return nil
	end

	for abilityIndex in pairs(managedIndices) do
		definition.managedIndices[#definition.managedIndices + 1] = abilityIndex
	end
	table.sort(definition.managedIndices)
	definition.defaultFacet = definition.facets[1].name
	return definition
end

function OvervodkaFacets:BuildFacetDefinition(heroName, facetName, facetKV, abilitiesKV)
	if type(facetKV) ~= "table" or IsTruthy(facetKV.Deprecated) then
		print(string.format("[OvervodkaFacets] Missing or deprecated facet %s/%s", heroName, facetName))
		return nil
	end

	local facet = {
		name = facetName,
		icon = tostring(facetKV.Icon or ""),
		color = tostring(facetKV.Color or "Gray"),
		gradient_id = tonumber(facetKV.GradientID) or 0,
		abilities = {},
	}

	if facetKV.Abilities == nil or facetKV.Abilities == "" then
		return facet
	end
	if type(facetKV.Abilities) ~= "table" then
		print(string.format("[OvervodkaFacets] Invalid Abilities block for %s/%s", heroName, facetName))
		return nil
	end

	for _, abilityKV in pairs(facetKV.Abilities) do
		local abilityName = type(abilityKV) == "table" and tostring(abilityKV.AbilityName or "") or ""
		local abilityIndex = type(abilityKV) == "table" and tonumber(abilityKV.AbilityIndex) or nil
		if abilityName == "" or abilityIndex == nil or abilityIndex < 0 or abilityIndex ~= math.floor(abilityIndex) or type(abilitiesKV[abilityName]) ~= "table" then
			print(string.format("[OvervodkaFacets] Invalid ability in %s/%s: %s @ %s", heroName, facetName, abilityName, tostring(abilityIndex)))
			return nil
		end
		if facet.abilities[abilityIndex] then
			print(string.format("[OvervodkaFacets] Duplicate ability index %d in %s/%s", abilityIndex, heroName, facetName))
			return nil
		end
		facet.abilities[abilityIndex] = {
			name = abilityName,
			autoLevel = IsTruthy(abilityKV.AutoLevelAbility),
		}
	end

	return facet
end

function OvervodkaFacets:PublishHeroDefinition(heroName, definition)
	local payload = {
		count = #definition.facets,
		base_abilities = {},
		talents = {},
	}
	for abilityIndex, abilityName in pairs(definition.baseAbilities) do
		payload.base_abilities[tostring(abilityIndex)] = abilityName
	end
	for talentOffset, abilityName in pairs(definition.talentAbilities) do
		payload.talents[tostring(talentOffset)] = abilityName
	end

	for index, facet in ipairs(definition.facets) do
		local facetAbilities = {}
		for abilityIndex, ability in pairs(facet.abilities) do
			facetAbilities[tostring(abilityIndex)] = ability.name
		end
		payload[tostring(index)] = {
			name = facet.name,
			icon = facet.icon,
			color = facet.color,
			gradient_id = facet.gradient_id,
			abilities = facetAbilities,
		}
	end
	CustomNetTables:SetTableValue("overvodka_facets", heroName, payload)
end

function OvervodkaFacets:IsSelectionOpen()
	local state = GameRules:State_Get()
	return state == DOTA_GAMERULES_STATE_HERO_SELECTION or state == DOTA_GAMERULES_STATE_STRATEGY_TIME
end

function OvervodkaFacets:PublishPlayerState(playerID)
	local selection = self.playerSelections[playerID]
	if not selection then
		return
	end
	CustomNetTables:SetTableValue("overvodka_facets", "player_" .. playerID, {
		hero_name = selection.heroName,
		facet_name = selection.facetName,
		locked = self:IsSelectionOpen() and 0 or 1,
		request_id = selection.requestID or 0,
	})
end

function OvervodkaFacets:EnsurePlayerSelection(playerID, heroName)
	-- Selection is available before the hero entity (and can already differ from it).
	local selectedHeroName = PlayerResource:GetSelectedHeroName(playerID)
	heroName = selectedHeroName ~= nil and selectedHeroName ~= "" and selectedHeroName or heroName
	if not heroName or heroName == "" then
		return self.playerSelections[playerID]
	end
	local definition = self.definitions[heroName]
	local selection = self.playerSelections[playerID]
	if selection and selection.heroName == heroName and (not definition or definition.byName[selection.facetName]) then
		return selection
	end

	selection = {
		heroName = heroName,
		facetName = definition and definition.defaultFacet or "",
	}
	self.playerSelections[playerID] = selection
	self:PublishPlayerState(playerID)
	return selection
end

function OvervodkaFacets:OnHeroSelected(playerID, heroName)
	playerID = tonumber(playerID)
	if playerID == nil or not PlayerResource:IsValidPlayerID(playerID) then
		return
	end

	local selection = self:EnsurePlayerSelection(playerID, heroName)
	if not selection or not self.definitions[selection.heroName] then
		return
	end
	local hero = PlayerResource:GetSelectedHeroEntity(playerID)
	if IsValidHandle(hero) and hero:GetUnitName() == selection.heroName and hero:GetPlayerOwnerID() == playerID
		and hero._overvodkaSelectedFacet ~= selection.facetName then
		self:ApplyToHero(hero)
	end
end

function OvervodkaFacets:RefreshPlayerSelections()
	if not self:IsSelectionOpen() then
		return
	end
	for playerID = 0, DOTA_MAX_TEAM_PLAYERS - 1 do
		self:OnHeroSelected(playerID)
	end
end

function OvervodkaFacets:OnGameRulesStateChange()
	self:RefreshPlayerSelections()
	for playerID in pairs(self.playerSelections) do
		self:PublishPlayerState(playerID)
	end
end

function OvervodkaFacets:OnFacetSelected(event)
	local playerID = tonumber(event and event.PlayerID)
	if playerID == nil or not PlayerResource:IsValidPlayerID(playerID) or not PlayerResource:GetPlayer(playerID) then
		return
	end
	local selection = self:EnsurePlayerSelection(playerID)
	if not selection then
		return
	end
	local requestID = tonumber(event.request_id)
	if requestID and requestID >= 0 and requestID <= 2147483647 and requestID == math.floor(requestID) then
		selection.requestID = requestID
	end
	if not self:IsSelectionOpen() then
		self:PublishPlayerState(playerID)
		return
	end

	local hero = PlayerResource:GetSelectedHeroEntity(playerID)
	local facetName = tostring(event.facet_name or "")
	local definition = self.definitions[selection.heroName]
	if not definition or not definition.byName[facetName] then
		self:PublishPlayerState(playerID)
		return
	end

	if IsValidHandle(hero) and hero:GetUnitName() == selection.heroName and hero:GetPlayerOwnerID() >= 0 then
		if hero:GetPlayerOwnerID() == playerID and
			(selection.facetName ~= facetName or hero._overvodkaSelectedFacet ~= facetName) then
			self:ApplyToHero(hero, facetName)
		end
	else
		selection.facetName = facetName
	end
	self:PublishPlayerState(playerID)
end

function OvervodkaFacets:ApplyToHero(hero, facetName)
	if not IsServer() or not IsValidHandle(hero) or not hero:IsRealHero() or hero:IsIllusion() then
		return
	end

	local playerID = hero:GetPlayerOwnerID()
	local heroName = hero:GetUnitName()
	local definition = self.definitions[heroName]
	local facetOverride = hero._overvodkaFacetOverride or hero._overvodkaDebugFacet
	if not definition or ((playerID == nil or playerID < 0) and not facetOverride) then
		return
	end

	local selection = facetOverride and {heroName = heroName, facetName = facetOverride}
		or self:EnsurePlayerSelection(playerID, heroName)
	if not selection or selection.heroName ~= heroName then
		return false
	end
	local facet = definition.byName[facetName or selection.facetName]
	if not facet then
		return false
	end
	if hero._overvodkaFacetOverride and hero._overvodkaSelectedFacet == facet.name then
		return true
	end

	if not hero._overvodkaFacetBaseAbilities then
		hero._overvodkaFacetBaseAbilities = {}
		for _, abilityIndex in ipairs(definition.managedIndices) do
			local ability = self:FindAbilityAtIndex(hero, abilityIndex)
			hero._overvodkaFacetBaseAbilities[abilityIndex] = IsValidHandle(ability) and ability:GetAbilityName() or false
		end
	end

	local previousAbilities = {}
	for _, abilityIndex in ipairs(definition.managedIndices) do
		local ability = self:FindAbilityAtIndex(hero, abilityIndex)
		previousAbilities[abilityIndex] = IsValidHandle(ability) and {
			name = ability:GetAbilityName(), state = self:CaptureAbilityState(ability),
		} or {}
	end
	local previousFacet = selection.facetName
	selection.facetName = facet.name
	local success, message = pcall(function()
		for _, abilityIndex in ipairs(definition.managedIndices) do
			local replacement = facet.abilities[abilityIndex]
			local desiredName = replacement and replacement.name or hero._overvodkaFacetBaseAbilities[abilityIndex]
			local applied, reason = self:SetAbilityAtIndex(hero, abilityIndex, desiredName ~= false and desiredName or nil, replacement and replacement.autoLevel)
			if not applied then error(reason) end
		end
	end)
	if not success then
		selection.facetName = previousFacet
		for _, abilityIndex in ipairs(definition.managedIndices) do
			local previous = previousAbilities[abilityIndex]
			local restored, reason = pcall(function()
				local applied, failure = self:SetAbilityAtIndex(hero, abilityIndex, previous.name)
				if not applied then error(failure) end
				if previous.state then
					local restoredAbility = self:FindAbilityAtIndex(hero, abilityIndex)
					if IsValidHandle(restoredAbility) then
						self:RestoreAbilityState(restoredAbility, previous.state)
					end
				end
			end)
			if not restored then
				hero._overvodkaSelectedFacet = nil
				message = tostring(message) .. "; rollback: " .. tostring(reason)
			end
		end
		message = string.format("[OvervodkaFacets] Failed to apply %s/%s: %s", heroName, facet.name, tostring(message))
		if hero._overvodkaFacetApplyError ~= message then print(message) end
		hero._overvodkaFacetApplyError = message
		return false
	end

	hero._overvodkaFacetApplyError = nil
	hero._overvodkaSelectedFacet = facet.name
	self:SyncSilvernameChair(hero, facet.name)
	self:EnsureUpgradeGrantedAbilitiesSync(hero)
	return true
end

function OvervodkaFacets:FindAbilityAtIndex(hero, abilityIndex)
	if not IsValidHandle(hero) or abilityIndex == nil then
		return nil
	end
	local direct = hero:GetAbilityByIndex(abilityIndex)
	if IsValidHandle(direct) and direct:GetAbilityIndex() == abilityIndex then
		return direct
	end
	for index = 0, hero:GetAbilityCount() - 1 do
		local ability = hero:GetAbilityByIndex(index)
		if IsValidHandle(ability) and ability:GetAbilityIndex() == abilityIndex then
			return ability
		end
	end
	return nil
end

function OvervodkaFacets:RemoveAbilityAndIntrinsic(hero, ability)
	if not IsValidHandle(ability) then
		return
	end

	local intrinsicName = ability.GetIntrinsicModifierName and ability:GetIntrinsicModifierName()
	if intrinsicName and intrinsicName ~= "" then
		hero:RemoveModifierByName(intrinsicName)
	end
	hero:RemoveAbilityByHandle(ability)
end

function OvervodkaFacets:SetAbilityAtIndex(hero, abilityIndex, desiredName, autoLevel)
	local current = self:FindAbilityAtIndex(hero, abilityIndex)
	local currentName = IsValidHandle(current) and current:GetAbilityName() or nil
	local inheritedLevel = IsValidHandle(current) and current:GetLevel() or 0
	local currentSlotCount = 0
	local matchingNameOutsideTarget = false
	if IsValidHandle(current) then
		for index = 0, hero:GetAbilityCount() - 1 do
			local indexedAbility = hero:GetAbilityByIndex(index)
			if indexedAbility == current then
				currentSlotCount = currentSlotCount + 1
			end
			if currentName ~= "generic_hidden" and IsValidHandle(indexedAbility) and indexedAbility ~= current and indexedAbility:GetAbilityName() == currentName then
				matchingNameOutsideTarget = true
			end
		end
	end

	if currentName == desiredName and currentSlotCount <= 1 and not matchingNameOutsideTarget then
		self:ConfigureAbility(current, inheritedLevel, autoLevel)
		return true
	end

	if IsValidHandle(current) then
		self:RemoveAbilityAndIntrinsic(hero, current)
	end
	if not desiredName then
		return true
	end

	if desiredName ~= "generic_hidden" then
		local stale = hero:FindAbilityByName(desiredName)
		local attempts = 0
		local cleanupLimit = hero:GetAbilityCount()
		while IsValidHandle(stale) and attempts < cleanupLimit do
			inheritedLevel = math.max(inheritedLevel, stale:GetLevel())
			self:RemoveAbilityAndIntrinsic(hero, stale)
			stale = hero:FindAbilityByName(desiredName)
			attempts = attempts + 1
		end
	end

	local added, desired = pcall(hero.AddAbility, hero, desiredName)
	if not added then
		local incomplete = hero:FindAbilityByName(desiredName)
		if IsValidHandle(incomplete) then self:RemoveAbilityAndIntrinsic(hero, incomplete) end
		return false, tostring(desired)
	end
	if not IsValidHandle(desired) then
		return false, "Failed to add " .. desiredName
	end

	if desired:GetAbilityIndex() ~= abilityIndex then
		desired:SetAbilityIndex(abilityIndex)
	end
	if desired:GetAbilityIndex() ~= abilityIndex then
		local reason = string.format("%s was added at index %d instead of %d", desiredName, desired:GetAbilityIndex(), abilityIndex)
		self:RemoveAbilityAndIntrinsic(hero, desired)
		return false, reason
	end
	self:ConfigureAbility(desired, inheritedLevel, autoLevel)
	return true
end

function OvervodkaFacets:GetSkinProfileAbility(hero, entry)
	if entry.index ~= nil then
		local byIndex = self:FindAbilityAtIndex(hero, entry.index)
		if IsValidHandle(byIndex) then
			return byIndex
		end
	end
	local ability = hero:FindAbilityByName(entry.base)
	if IsValidHandle(ability) then
		return ability
	end
	return hero:FindAbilityByName(entry.skin)
end

function OvervodkaFacets:IsSkinAbilityProfileSafe(hero, profile)
	if hero:IsChanneling() then
		return false
	end

	for _, entry in ipairs(profile.abilities) do
		local ability = self:GetSkinProfileAbility(hero, entry)
		if IsValidHandle(ability) then
			if ability:IsInAbilityPhase() or ability:IsChanneling() or ability:GetToggleState() then
				return false
			end
			if entry.index ~= nil then
				local allowedReferences = entry.intrinsic and 1 or 0
				if ability:NumModifiersUsingAbility() > allowedReferences then
					return false
				end
			end
		end
	end
	return true
end

function OvervodkaFacets:CaptureAbilityState(ability)
	return {
		level = ability:GetLevel(),
		cooldown = math.max(ability:GetCooldownTimeRemaining(), 0),
		charges = ability:GetCurrentAbilityCharges(),
		autocast = ability:GetAutoCastState(),
		hidden = ability:IsHidden(),
		activated = ability:IsActivated(),
	}
end

function OvervodkaFacets:RestoreAbilityState(ability, state)
	ability:SetLevel(math.min(state.level, ability:GetMaxLevel()))
	ability:EndCooldown()
	if state.cooldown > 0 then
		ability:StartCooldown(state.cooldown)
	end
	ability:SetCurrentAbilityCharges(state.charges)
	if ability:GetAutoCastState() ~= state.autocast then
		ability:ToggleAutoCast()
	end
	ability:SetHidden(state.hidden)
	ability:SetActivated(state.activated)
	ability:MarkAbilityButtonDirty()
end

function OvervodkaFacets:ReplaceAbilityPreservingState(hero, entry, desiredName)
	local current = self:GetSkinProfileAbility(hero, entry)
	if not IsValidHandle(current) then
		return false
	end
	if current:GetAbilityName() == desiredName then
		return true
	end

	local currentName = current:GetAbilityName()
	local currentIndex = current:GetAbilityIndex()
	local state = self:CaptureAbilityState(current)
	local stale = hero:FindAbilityByName(desiredName)
	if IsValidHandle(stale) then
		self:RemoveAbilityAndIntrinsic(hero, stale)
	end

	self:RemoveAbilityAndIntrinsic(hero, current)
	local desired = hero:AddAbility(desiredName)
	if not IsValidHandle(desired) then
		local rollback = hero:AddAbility(currentName)
		if IsValidHandle(rollback) then
			self:RestoreAbilityState(rollback, state)
		end
		print(string.format("[OvervodkaFacets] Failed to replace %s with %s on %s", currentName, desiredName, hero:GetUnitName()))
		return false
	end

	if desired:GetAbilityIndex() ~= currentIndex then
		desired:SetAbilityIndex(currentIndex)
	end
	self:RestoreAbilityState(desired, state)
	if entry.intrinsic then
		desired:RefreshIntrinsicModifier()
	end
	return true
end

function OvervodkaFacets:ApplySkinAbilityProfileNow(hero, profile, useSkin)
	for _, entry in ipairs(profile.abilities) do
		local current = self:GetSkinProfileAbility(hero, entry)
		local currentName = IsValidHandle(current) and current:GetAbilityName() or ""
		if currentName ~= entry.base and currentName ~= entry.skin then
			print(string.format("[OvervodkaFacets] Missing skin-profile ability %s/%s on %s", entry.base, entry.skin, hero:GetUnitName()))
			return false
		end
	end
	for _, entry in ipairs(profile.abilities) do
		local desiredName = useSkin and entry.skin or entry.base
		if not self:ReplaceAbilityPreservingState(hero, entry, desiredName) then
			return false
		end
	end
	hero._overvodkaSkinAbilityActive = useSkin
	if not hero:IsIllusion() then
		for _, candidate in pairs(HeroList:GetAllHeroes()) do
			if candidate ~= hero and candidate:IsIllusion() and candidate:GetPlayerOwnerID() == hero:GetPlayerOwnerID() and candidate:GetUnitName() == hero:GetUnitName() then
				self:ApplySkinAbilityProfile(candidate, useSkin and profile.skin or nil)
			end
		end
	end
	return true
end

function OvervodkaFacets:ApplySkinAbilityProfile(hero, equippedSkin)
	if not IsServer() or not IsValidHandle(hero) or not hero:IsHero() then
		return
	end

	local profile = SKIN_ABILITY_PROFILES[hero:GetUnitName()]
	if not profile then
		return
	end

	hero._overvodkaSkinAbilityRequested = equippedSkin == profile.skin
	if hero._overvodkaSkinAbilityTimer then
		return
	end
	if self:IsSkinAbilityProfileSafe(hero, profile) then
		self:ApplySkinAbilityProfileNow(hero, profile, hero._overvodkaSkinAbilityRequested)
		return
	end

	hero._overvodkaSkinAbilityTimer = true
	Timers:CreateTimer(0.1, function()
		if not IsValidHandle(hero) then
			return nil
		end
		if not self:IsSkinAbilityProfileSafe(hero, profile) then
			return 0.1
		end
		self:ApplySkinAbilityProfileNow(hero, profile, hero._overvodkaSkinAbilityRequested)
		hero._overvodkaSkinAbilityTimer = nil
		return nil
	end)
end

function OvervodkaFacets:ConfigureAbility(ability, inheritedLevel, autoLevel)
	if not IsValidHandle(ability) then
		return
	end
	if ability:GetAbilityName() == "generic_hidden" then
		ability:SetHidden(true)
		ability:SetActivated(false)
		ability:MarkAbilityButtonDirty()
		return
	end
	local abilityKV = ability:GetAbilityKeyValues() or {}
	if self:SyncUpgradeGrantedAbility(ability, inheritedLevel, abilityKV) then
		return
	end
	local level = math.min(tonumber(inheritedLevel) or 0, ability:GetMaxLevel())
	if autoLevel or IsTruthy(abilityKV.Innate) then
		level = math.max(level, 1)
	end
	ability:SetLevel(level)
	ability:SetHidden(false)
	ability:SetActivated(true)
	ability:MarkAbilityButtonDirty()
end

function OvervodkaFacets:SyncUpgradeGrantedAbility(ability, inheritedLevel, abilityKV)
	if not IsValidHandle(ability) then
		return false
	end

	abilityKV = abilityKV or ability:GetAbilityKeyValues() or {}
	local grantedByScepter = IsTruthy(abilityKV.IsGrantedByScepter)
	local grantedByShard = IsTruthy(abilityKV.IsGrantedByShard)
	if not grantedByScepter and not grantedByShard then
		return false
	end

	local caster = ability:GetCaster()
	local hasUpgrade = IsValidHandle(caster) and (
		(grantedByScepter and caster:HasScepter()) or
		(grantedByShard and caster:HasShard())
	)
	local desiredLevel = 0
	if hasUpgrade then
		desiredLevel = math.max(tonumber(inheritedLevel) or ability:GetLevel(), 1)
		desiredLevel = math.min(desiredLevel, ability:GetMaxLevel())
	end

	if ability:GetLevel() ~= desiredLevel then
		ability:SetLevel(desiredLevel)
	end
	ability:SetHidden(not hasUpgrade)
	ability:SetActivated(hasUpgrade)

	local intrinsicName = ability.GetIntrinsicModifierName and ability:GetIntrinsicModifierName()
	if intrinsicName and intrinsicName ~= "" and IsValidHandle(caster) then
		local intrinsic = caster:FindModifierByName(intrinsicName)
		if hasUpgrade and not IsValidHandle(intrinsic) then
			ability:RefreshIntrinsicModifier()
		elseif not hasUpgrade and IsValidHandle(intrinsic) then
			caster:RemoveModifierByName(intrinsicName)
		end
	end
	ability:MarkAbilityButtonDirty()
	return true
end

function OvervodkaFacets:EnsureUpgradeGrantedAbilitiesSync(hero)
	if hero._overvodkaFacetUpgradeSync then
		return
	end
	hero._overvodkaFacetUpgradeSync = true

	Timers:CreateTimer(function()
		if not IsValidHandle(hero) then
			return nil
		end

		local definition = self.definitions[hero:GetUnitName()]
		if not definition then
			hero._overvodkaFacetUpgradeSync = nil
			return nil
		end

		for _, abilityIndex in ipairs(definition.managedIndices) do
			self:SyncUpgradeGrantedAbility(self:FindAbilityAtIndex(hero, abilityIndex))
		end
		return 0.5
	end)
end

function OvervodkaFacets:GetSelectedFacetForHero(hero)
	if not IsValidHandle(hero) then
		return nil
	end
	local facetOverride = hero._overvodkaFacetOverride or hero._overvodkaDebugFacet
	if facetOverride then
		return hero._overvodkaSelectedFacet or facetOverride
	end
	local playerID = hero:GetPlayerOwnerID()
	local selection = playerID ~= nil and self.playerSelections[playerID] or nil
	if selection and selection.heroName == hero:GetUnitName() then
		return selection.facetName
	end
	return hero._overvodkaSelectedFacet
end

function OvervodkaFacets:SyncSilvernameChair(hero, facetName)
	if hero:GetUnitName() ~= "npc_dota_hero_phoenix" then
		return
	end

	local chair = hero._overvodkaFacetChair
	if chair and not IsValidHandle(chair) then
		hero._overvodkaFacetChair = nil
		chair = nil
	end

	if facetName ~= "silvername_facet_2" then
		if IsValidHandle(chair) then
			hero:RemoveItem(chair)
			hero._overvodkaFacetChair = nil
		end
		return
	end
	if IsValidHandle(chair) or hero._overvodkaFacetChairPending then
		return
	end

	hero._overvodkaFacetChairPending = true
	Timers:CreateTimer(0.2, function()
		hero._overvodkaFacetChairPending = false
		if not IsValidHandle(hero) or self:GetSelectedFacetForHero(hero) ~= "silvername_facet_2" then
			return
		end
		local item = hero:AddItemByName("item_silvername_chair")
		if IsValidHandle(item) then
			item:SetSellable(false)
			hero._overvodkaFacetChair = item
		end
	end)
end

function OvervodkaFacets:GetFacetValueDelta(baseRaw, facetRaw, level)
	local facetToken = GetLevelToken(facetRaw, level)
	if not facetToken then
		return nil
	end

	local operator = string.sub(facetToken, 1, 1)
	if operator == "=" then
		local facetValue = tonumber(string.sub(facetToken, 2))
		local baseToken = GetLevelToken(baseRaw, level)
		local baseValue = baseToken and tonumber((string.gsub(baseToken, "^=", ""))) or nil
		if facetValue == nil or baseValue == nil then
			return nil
		end
		return facetValue - baseValue
	end

	return tonumber(facetToken)
end

function OvervodkaFacets:AbilityTuningValueFilter(event)
	local abilityIndex = tonumber(event.entindex_ability_const)
	local ability = abilityIndex and EntIndexToHScript(abilityIndex) or nil
	if not IsValidHandle(ability) then
		return true
	end

	local caster = ability:GetCaster()
	local facetName = self:GetSelectedFacetForHero(caster)
	local valueName = tostring(event.value_name_const or "")
	if not facetName or valueName == "" then
		return true
	end

	local abilityKV = ability:GetAbilityKeyValues() or {}
	local abilityValues = abilityKV.AbilityValues
	local valueKV = type(abilityValues) == "table" and abilityValues[valueName] or nil
	local facetValue = type(valueKV) == "table" and valueKV["special_bonus_facet_" .. facetName] or nil
	if facetValue == nil then
		return true
	end

	local delta = self:GetFacetValueDelta(valueKV.value, facetValue, math.max(ability:GetLevel(), 1))
	if delta ~= nil then
		event.value = (tonumber(event.value) or 0) + delta
	end
	return true
end

function OvervodkaFacets:RunSelfCheck(abilitiesKV)
	assert(self.loadedFacetCount == EXPECTED_FACET_COUNT, "OvervodkaFacets facet validation failed")
	for heroName, definition in pairs(self.definitions) do
		for talentOffset = 0, 7 do
			assert(definition.talentAbilities[talentOffset] ~= nil, string.format("OvervodkaFacets missing talent slot %s/%d", heroName, talentOffset))
		end
		for _, facet in ipairs(definition.facets) do
			for abilityIndex in pairs(facet.abilities) do
				assert(definition.baseAbilities[abilityIndex] ~= nil, string.format("OvervodkaFacets missing base ability slot %s/%s/%d", heroName, facet.name, abilityIndex))
			end
		end
	end
	for heroName, profile in pairs(SKIN_ABILITY_PROFILES) do
		local names = {}
		local indices = {}
		for _, entry in ipairs(profile.abilities) do
			assert(type(abilitiesKV[entry.base]) == "table", string.format("OvervodkaFacets missing skin base ability %s/%s", heroName, entry.base))
			assert(type(abilitiesKV[entry.skin]) == "table", string.format("OvervodkaFacets missing skin ability %s/%s", heroName, entry.skin))
			assert(entry.base ~= entry.skin and not names[entry.base] and not names[entry.skin], string.format("OvervodkaFacets duplicate skin mapping %s/%s", heroName, entry.base))
			names[entry.base] = true
			names[entry.skin] = true
			if entry.index ~= nil then
				assert(not indices[entry.index], string.format("OvervodkaFacets duplicate skin slot %s/%d", heroName, entry.index))
				indices[entry.index] = true
			end
		end
	end
	assert(self:GetFacetValueDelta("10", "=20", 1) == 10, "OvervodkaFacets '=' parser failed")
	assert(self:GetFacetValueDelta("10", "+5", 1) == 5, "OvervodkaFacets '+' parser failed")
	assert(self:GetFacetValueDelta("10", "-5", 1) == -5, "OvervodkaFacets '-' parser failed")
end

return OvervodkaFacets
