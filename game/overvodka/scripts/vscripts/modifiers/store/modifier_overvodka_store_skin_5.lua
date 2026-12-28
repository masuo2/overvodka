modifier_overvodka_store_skin_5 = class({
    IsHidden                = function(self) return true end,
    IsPurgable              = function(self) return false end,
    IsPurgeException        = function(self) return false end,
    IsDebuff                = function(self) return false end,
    RemoveOnDeath           = function(self) return false end,
    IsPermanent             = function(self) return true end,
    GetAttributes           = function(self) return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE + MODIFIER_ATTRIBUTE_PERMANENT end,
})

local SKIN5_PROPS = {
	{ field = "back", model = "models/heroes/brewmaster/back.vmdl" },
	{ field = "barrel", model = "models/heroes/brewmaster/barrel.vmdl" },
	{ field = "bracers", model = "models/heroes/brewmaster/bracer.vmdl" },
	{ field = "weapon", model = "models/heroes/brewmaster/weapon.vmdl" },
}

local function _RemoveSkin5Prop(prop)
	if not prop or prop:IsNull() then return end
	if prop.AddEffects then prop:AddEffects(EF_NODRAW) end
	Timers:CreateTimer(FrameTime(), function()
		if prop and not prop:IsNull() then
			UTIL_Remove(prop)
		end
	end)
end

function modifier_overvodka_store_skin_5:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	self._props = {}
	for _, spec in ipairs(SKIN5_PROPS) do
		_RemoveSkin5Prop(parent[spec.field])
		local prop = SpawnEntityFromTableSynchronous("prop_dynamic", {model = spec.model})
		if prop and not prop:IsNull() then
			prop:FollowEntity(parent, true)
			parent[spec.field] = prop
			self._props[spec.field] = prop
		else
			parent[spec.field] = nil
		end
	end
end

function modifier_overvodka_store_skin_5:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	local saved = self._props or {}
	self._props = nil
	for _, spec in ipairs(SKIN5_PROPS) do
		local prop = (parent and not parent:IsNull() and parent[spec.field]) or saved[spec.field]
		if parent and not parent:IsNull() then
			parent[spec.field] = nil
		end
		_RemoveSkin5Prop(prop)
	end
end

function modifier_overvodka_store_skin_5:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_MODEL_SCALE,
		MODIFIER_PROPERTY_TRANSLATE_ATTACK_SOUND
	}
end

function modifier_overvodka_store_skin_5:GetModifierModelChange()
	return "models/heroes/brewmaster/brewmaster.vmdl"
end

function modifier_overvodka_store_skin_5:GetModifierModelScale()
	return -40
end

function modifier_overvodka_store_skin_5:GetAttackSound()
	return "Hero_Brewmaster.Attack"
end