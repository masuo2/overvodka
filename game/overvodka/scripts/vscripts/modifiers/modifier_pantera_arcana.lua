modifier_pantera_arcana = class({})

local PANTERA_BAG_MODEL = "models/pantera/shoulder_handbag.vmdl"

local function IsValidPanteraProp(prop)
	return prop and IsValidEntity(prop) and not prop:IsNull()
end

function modifier_pantera_arcana:IsHidden() return true end
function modifier_pantera_arcana:IsPurgable() return false end
function modifier_pantera_arcana:IsPurgeException() return false end
function modifier_pantera_arcana:IsPermanent() return true end
function modifier_pantera_arcana:RemoveOnDeath() return false end
function modifier_pantera_arcana:AllowIllusionDuplicate() return true end

function modifier_pantera_arcana:GetAttributes()
	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_pantera_arcana:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_MODEL_SCALE_CONSTANT,
		MODIFIER_EVENT_ON_DEATH,
		MODIFIER_EVENT_ON_RESPAWN,
	}
end

function modifier_pantera_arcana:GetModifierModelChange()
	return "models/pantera/pantera.vmdl"
end

function modifier_pantera_arcana:GetModifierModelScaleConstant()
	return -0.15
end

function modifier_pantera_arcana:_SetEpsteinFolderVisible(visible)
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	local folder = parent.weapon
	if not IsValidPanteraProp(folder) then return end

	folder:SetModelScale(visible and 0.5 or 0)
	if visible then
		folder:SetParent(parent, "attach_weapon")
		folder:SetLocalOrigin(Vector(0, 0, 0))
		folder:SetLocalAngles(0, 0, 0)
	end
end

function modifier_pantera_arcana:_RemoveBag()
	if IsValidPanteraProp(self.bag) then
		UTIL_Remove(self.bag)
	end
	self.bag = nil
end

function modifier_pantera_arcana:SetBagVisible(visible)
	if IsValidPanteraProp(self.bag) then
		self.bag:SetModelScale(visible and 0.5 or 0)
	end
end

function modifier_pantera_arcana:_CreateBag()
	self:_RemoveBag()

	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end

	local bag = SpawnEntityFromTableSynchronous("prop_dynamic", { model = PANTERA_BAG_MODEL })
	if not IsValidPanteraProp(bag) then return end

	bag:FollowEntity(parent, true)
	bag:SetParent(parent, "attach_weapon")
	bag:SetLocalOrigin(Vector(0, 0, 0))
	bag:SetLocalAngles(0, 0, 0)
	self.bag = bag
	self:SetBagVisible(not parent:HasModifier("modifier_epstein_e_dance"))
end

function modifier_pantera_arcana:OnCreated()
	if not IsServer() then return end
	self:_SetEpsteinFolderVisible(false)
	self:_CreateBag()
	self:StartIntervalThink(0.1)
end

function modifier_pantera_arcana:OnRefresh()
	if not IsServer() then return end
	self:_SetEpsteinFolderVisible(false)
	self:_CreateBag()
	self:StartIntervalThink(0.1)
end

function modifier_pantera_arcana:OnIntervalThink()
	self:_SetEpsteinFolderVisible(false)
	self:StartIntervalThink(-1)
end

function modifier_pantera_arcana:OnDeath(params)
	if not IsServer() or params.unit ~= self:GetParent() then return end
	self:_RemoveBag()
end

function modifier_pantera_arcana:OnRespawn(params)
	if not IsServer() or params.unit ~= self:GetParent() then return end
	self:_SetEpsteinFolderVisible(false)
	self:_CreateBag()
end

function modifier_pantera_arcana:OnDestroy()
	if not IsServer() then return end
	self:_RemoveBag()
	self:_SetEpsteinFolderVisible(true)
end
