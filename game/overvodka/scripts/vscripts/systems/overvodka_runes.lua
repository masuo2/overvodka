OvervodkaRunes = OvervodkaRunes or class({})

OvervodkaRunes.RUNE_MARKER_PREFIX = "npc_overvodka_rune_marker_"

OvervodkaRunes.RUNE_ITEM_PREFIX = "item_overvodka_rune_"

OvervodkaRunes.debug = false

local POWER_RUNE_FIRST_SPAWN_TIME       = 0
local POWER_RUNE_SPAWN_INTERVAL         = 60
local POWER_RUNE_SPAWN_INTERVAL_TOOLS   = 15

local RUNE_MARKER_REMOVE_DELAY          = 1.0
local RUNE_RECORD_FALLBACK_RADIUS       = 600

OvervodkaRunes.PowerRunes = {
	{
		name     = "amplify_damage",
		item     = "item_overvodka_rune_amplify_damage",
		particle = "particles/generic_gameplay/rune_doubledamage.vpcf",
		sound    = "Rune.DD",
		modifier = "modifier_rune_doubledamage",
		duration = 45,
		weight   = 1,
	},
	{
		name     = "haste",
		item     = "item_overvodka_rune_haste",
		particle = "particles/generic_gameplay/rune_haste.vpcf",
		sound    = "Rune.Haste",
		modifier = "modifier_rune_haste",
		duration = 22,
		weight   = 1,
	},
	{
		name     = "regen",
		item     = "item_overvodka_rune_regen",
		particle = "particles/generic_gameplay/rune_regeneration.vpcf",
		sound    = "Rune.Regen",
		modifier = "modifier_rune_regen",
		duration = 30,
		weight   = 1,
	},
	{
		name     = "illusion",
		item     = "item_overvodka_rune_illusion",
		particle = "particles/generic_gameplay/rune_illusion.vpcf",
		sound    = "Rune.Illusion",
		modifier = "modifier_rune_illusion",
		duration = 0.1,
		weight   = 1,
	},
	{
		name     = "shield",
		item     = "item_overvodka_rune_shield",
		particle = "particles/generic_gameplay/rune_shield.vpcf",
		sound    = "Rune.Shield",
		modifier = "modifier_rune_shield",
		duration = 75,
		weight   = 1,
	},
	{
		name     = "invis",
		item     = "item_overvodka_rune_invis",
		particle = "particles/generic_gameplay/rune_invisibility.vpcf",
		sound    = "Rune.Invis",
		modifier = "modifier_rune_invis",
		duration = 45,
		weight   = 1,
	},
	{
		name     = "arcane",
		item     = "item_overvodka_rune_arcane",
		particle = "particles/generic_gameplay/rune_arcane.vpcf",
		sound    = "Rune.Arcane",
		modifier = "modifier_rune_arcane",
		duration = 50,
		weight   = 1,
	},
}

function OvervodkaRunes:Log(...)
	if self.debug then
		print("[OvervodkaRunes]", ...)
	end
end

function OvervodkaRunes:BuildLookups()
	self.runeByName = {}
	self.runeByItem = {}
	self.totalWeight = 0
	for _, def in ipairs(self.PowerRunes) do
		self.runeByName[def.name] = def
		self.runeByItem[def.item] = def
		self.totalWeight = self.totalWeight + (def.weight or 1)
	end
end

function OvervodkaRunes:Init()
	if not IsServer() then return end
	if self.initialized then return end

	if Is5v5() then
		self:Log("Skip init on overvodka_5x5 (native rune logic in use)")
		return
	end

	self.initialized = true
	self:BuildLookups()

	self.runes = { power = {} }
	self.runeRecordsByEntityIndex = {}
	self.powerRuneLocations = {}

	self:FindAndRemoveNativeSpawners()

	self:StartSpawnTimers()

	self:Log("Initialized. Power rune locations:", #self.powerRuneLocations)
end

function OvervodkaRunes:FindAndRemoveNativeSpawners()
	local spawners = {}
	for _, sp in pairs(Entities:FindAllByClassname("dota_item_rune_spawner_powerup")) do
		table.insert(spawners, sp)
	end
	for _, sp in pairs(Entities:FindAllByName("dota_item_rune_spawner")) do
		table.insert(spawners, sp)
	end

	for _, sp in pairs(spawners) do
		if sp and not sp:IsNull() then
			table.insert(self.powerRuneLocations, sp:GetAbsOrigin())
			sp:RemoveSelf()
		end
	end

	if #self.powerRuneLocations == 0 then
		local i = 1
		while true do
			local ent = Entities:FindByName(nil, "overvodka_rune_spawner_" .. i)
			if not ent then break end
			table.insert(self.powerRuneLocations, ent:GetAbsOrigin())
			i = i + 1
		end
	end

	for _, rune in pairs(Entities:FindAllByClassname("dota_item_rune")) do
		if rune and not rune:IsNull() then
			UTIL_Remove(rune)
		end
	end

	self:Log("Removed", #spawners, "native spawners; power rune locations:", #self.powerRuneLocations)
end

function OvervodkaRunes:StartSpawnTimers()
	if #self.powerRuneLocations == 0 then
		self:Log("No power rune locations found — spawn timer not started")
		return
	end

	Timers:CreateTimer(POWER_RUNE_FIRST_SPAWN_TIME, function()
		return self:SpawnPowerRunes()
	end)
end

function OvervodkaRunes:GetPowerRuneInterval()
	if IsInToolsMode() then
		return POWER_RUNE_SPAWN_INTERVAL_TOOLS
	end
	return POWER_RUNE_SPAWN_INTERVAL
end

function OvervodkaRunes:SpawnPowerRunes()
	self:RemoveRunes("power")

	for _, position in pairs(self.powerRuneLocations) do
		local def = self:PickWeightedRune()
		if def then
			self:CreateRuneAtPosition(def, position, "power")
		end
	end

	self:Log("Spawned power runes at", #self.powerRuneLocations, "locations")

	return self:GetPowerRuneInterval()
end

function OvervodkaRunes:PickWeightedRune()
	if not self.totalWeight or self.totalWeight <= 0 then
		return self.PowerRunes[1]
	end

	local roll = RandomFloat(0, self.totalWeight)
	local accum = 0
	for _, def in ipairs(self.PowerRunes) do
		accum = accum + (def.weight or 1)
		if roll <= accum then
			return def
		end
	end
	return self.PowerRunes[#self.PowerRunes]
end

function OvervodkaRunes:CreateRuneAtPosition(runeDef, position, group)
	local item = CreateItem(runeDef.item, nil, nil)
	if not item then
		self:Log("CreateItem failed for", runeDef.item)
		return
	end

	local container = CreateItemOnPositionForLaunch(position, item)

	local particle = ParticleManager:CreateParticle(runeDef.particle, PATTACH_CUSTOMORIGIN, container)
	ParticleManager:SetParticleControl(particle, 0, position)

	local marker = CreateUnitByName(self.RUNE_MARKER_PREFIX .. runeDef.name, position, false, nil, nil, DOTA_TEAM_NEUTRALS)
	if marker and not marker:IsNull() then
		marker:AddNewModifier(marker, nil, "modifier_overvodka_rune_marker", {})
	end

	local record = {
		container = container,
		item      = item,
		particle  = particle,
		marker    = marker,
		def       = runeDef,
		position  = position,
	}
	self:RegisterRune(record, group)
	return record
end

function OvervodkaRunes:RegisterRune(record, group)
	self.runeRecordsByEntityIndex = self.runeRecordsByEntityIndex or {}
	self.runes[group] = self.runes[group] or {}
	table.insert(self.runes[group], record)

	if record.item and not record.item:IsNull() then
		record.itemEntIndex = record.item:entindex()
		self.runeRecordsByEntityIndex[record.itemEntIndex] = record
	end
	if record.container and not record.container:IsNull() then
		record.containerEntIndex = record.container:entindex()
		self.runeRecordsByEntityIndex[record.containerEntIndex] = record
	end
end

function OvervodkaRunes:RemoveRunes(group)
	local list = self.runes[group]
	if not list then return end
	for _, record in pairs(list) do
		self:CleanupRuneRecord(record)
	end
	self.runes[group] = {}
end

function OvervodkaRunes:CleanupRuneRecord(record)
	if not record then return end
	self.runeRecordsByEntityIndex = self.runeRecordsByEntityIndex or {}
	self:Log(
		"CleanupRuneRecord",
		record.def and record.def.name or "unknown",
		"item:", record.itemEntIndex or "nil",
		"marker:", record.marker and not record.marker:IsNull() and record.marker:entindex() or "nil"
	)

	if record.itemEntIndex then
		self.runeRecordsByEntityIndex[record.itemEntIndex] = nil
	end
	if record.containerEntIndex then
		self.runeRecordsByEntityIndex[record.containerEntIndex] = nil
	end

	if record.particle then
		ParticleManager:DestroyParticle(record.particle, true)
		ParticleManager:ReleaseParticleIndex(record.particle)
		record.particle = nil
	end

	if record.marker and not record.marker:IsNull() then
		local marker = record.marker
		marker:AddNewModifier(marker, nil, "modifier_not_on_minimap", {})
		self:Log("Removing rune marker", marker:GetUnitName(), "at", marker:GetAbsOrigin())
		Timers:CreateTimer(RUNE_MARKER_REMOVE_DELAY, function()
			if marker and not marker:IsNull() then
				marker:RemoveSelf()
			end
		end)
		record.marker = nil
	end

	if record.item and not record.item:IsNull() then
		UTIL_Remove(record.item)
	end
	record.item = nil
	if record.container and not record.container:IsNull() then
		UTIL_Remove(record.container)
	end
	record.container = nil
end

function OvervodkaRunes:FindRuneRecord(entity, hero)
	self.runeRecordsByEntityIndex = self.runeRecordsByEntityIndex or {}
	local entityIndex = entity and not entity:IsNull() and entity:entindex() or nil
	if entityIndex and self.runeRecordsByEntityIndex[entityIndex] then
		return self.runeRecordsByEntityIndex[entityIndex]
	end

	if entity and not entity:IsNull() and entity.GetContainedItem then
		local containedItem = entity:GetContainedItem()
		local containedIndex = containedItem and not containedItem:IsNull() and containedItem:entindex() or nil
		if containedIndex and self.runeRecordsByEntityIndex[containedIndex] then
			return self.runeRecordsByEntityIndex[containedIndex]
		end
	end

	local itemName = entity and not entity:IsNull() and entity.GetAbilityName and entity:GetAbilityName() or nil
	local heroPosition = hero and not hero:IsNull() and hero:GetAbsOrigin() or nil
	if not itemName or not heroPosition then return nil end

	local closestRecord
	local closestDistance
	for _, list in pairs(self.runes or {}) do
		for _, record in pairs(list) do
			local recordItemName = record.item and not record.item:IsNull() and record.item:GetAbilityName() or nil
			if recordItemName == itemName then
				local recordPosition = record.marker and not record.marker:IsNull()
					and record.marker:GetAbsOrigin()
					or record.position
				local distance = recordPosition and (heroPosition - recordPosition):Length2D() or math.huge
				if not closestDistance or distance < closestDistance then
					closestRecord = record
					closestDistance = distance
				end
			end
		end
	end
	if closestDistance and closestDistance <= RUNE_RECORD_FALLBACK_RADIUS then
		return closestRecord
	end
	return nil
end

function OvervodkaRunes:RemoveRuneByEntity(entity, hero)
	local record = self:FindRuneRecord(entity, hero)
	if not record then
		self:Log("RemoveRuneByEntity: record not found for entity", entity and entity:entindex() or "nil")
		return false
	end

	for _, list in pairs(self.runes or {}) do
		for idx, candidate in pairs(list) do
			if candidate == record then
				self:CleanupRuneRecord(record)
				table.remove(list, idx)
				return true
			end
		end
	end

	self:Log("RemoveRuneByEntity: record found but missing from rune groups")
	return false
end

function OvervodkaRunes:OnRuneItemPickedUp(item, hero)
	if not item or item:IsNull() then return end

	local itemName = item:GetAbilityName()

	self:RemoveRuneByEntity(item, hero)

	if hero and not hero:IsNull() and IsRealHero(hero) then
		self:PickupRune(itemName, hero, false)
	end

	if not item:IsNull() then
		UTIL_Remove(item)
	end
end

function OvervodkaRunes:PickupRune(itemName, hero, activatedByBottle)
	local runeName = self:NormalizeRuneName(itemName)
	if not runeName then
		self:Log("PickupRune: unknown rune", tostring(itemName))
		return
	end

	self:Log("PickupRune", runeName, "by", hero and hero:GetUnitName() or "nil",
		"bottle:", tostring(activatedByBottle))

	if not activatedByBottle then
		local bottle = self:FindEmptyBottle(hero)
		if bottle then
			bottle:SetStorageRune(runeName)
			return
		end
	end

	self:ActivateRune(hero, runeName, activatedByBottle)
end

function OvervodkaRunes:FindEmptyBottle(hero)
	if not hero or hero:IsNull() then return nil end

	for slot = 0, 5 do
		local item = hero:GetItemInSlot(slot)
		if item and not item:IsNull()
			and item:GetAbilityName() == "item_overvodka_bottle"
			and not item.StoredRune then
			return item
		end
	end

	return nil
end

function OvervodkaRunes:EmitRuneSoundForTeam(soundName, hero)
	if not IsServer() then return end
	if not soundName or not hero or hero:IsNull() then return end

	local team = hero:GetTeamNumber()
	for i = 1, PlayerResource:GetPlayerCountForTeam(team) do
		local playerID = PlayerResource:GetNthPlayerIDOnTeam(team, i)
		if playerID ~= -1 and PlayerResource:IsValidPlayerID(playerID) then
			local player = PlayerResource:GetPlayer(playerID)
			if player then
				EmitSoundOnClient(soundName, player)
			end
		end
	end
end

function OvervodkaRunes:ActivateRune(hero, runeName, activatedByBottle, durationBonusPct)
	if not hero or hero:IsNull() then return end

	local def = self.runeByName[runeName]
	if not def then
		self:Log("ActivateRune: unknown rune", tostring(runeName))
		return
	end

	local duration = def.duration * (1 + (durationBonusPct or 0) / 100)
	hero:AddNewModifier(hero, nil, def.modifier, { duration = duration })

	if def.sound then
		self:EmitRuneSoundForTeam(def.sound, hero)
	end

	self:Log("ActivateRune", runeName, "->", def.modifier, "dur", duration,
		"bottle:", tostring(activatedByBottle), "on", hero:GetUnitName())
end

function OvervodkaRunes:NormalizeRuneName(itemNameOrRuneName)
	if not itemNameOrRuneName then return nil end

	if self.runeByName and self.runeByName[itemNameOrRuneName] then
		return itemNameOrRuneName
	end
	if self.runeByItem and self.runeByItem[itemNameOrRuneName] then
		return self.runeByItem[itemNameOrRuneName].name
	end
	local stripped = string.gsub(itemNameOrRuneName, "^" .. self.RUNE_ITEM_PREFIX, "")
	if self.runeByName and self.runeByName[stripped] then
		return stripped
	end

	return nil
end

modifier_overvodka_rune_marker = class({})

function modifier_overvodka_rune_marker:IsHidden() return true end
function modifier_overvodka_rune_marker:IsPurgable() return false end
function modifier_overvodka_rune_marker:IsPurgeException() return false end
function modifier_overvodka_rune_marker:RemoveOnDeath() return false end

function modifier_overvodka_rune_marker:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE]      = true,
		[MODIFIER_STATE_UNSELECTABLE] 	   = true,
		[MODIFIER_STATE_ATTACK_IMMUNE]     = true,
		[MODIFIER_STATE_NO_HEALTH_BAR]     = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

return OvervodkaRunes
