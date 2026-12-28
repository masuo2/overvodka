modifier_overvodka_store_skin_1 = class({
    IsHidden                = function(self) return true end,
    IsPurgable              = function(self) return false end,
    IsPurgeException        = function(self) return false end,
    IsDebuff                = function(self) return false end,
    RemoveOnDeath           = function(self) return false end,
    IsPermanent             = function(self) return true end,
    GetAttributes           = function(self) return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE + MODIFIER_ATTRIBUTE_PERMANENT end,
})

local function _RemoveLitProp(prop)
	if not prop or prop:IsNull() then return end
	if prop.AddEffects then prop:AddEffects(EF_NODRAW) end
	Timers:CreateTimer(FrameTime(), function()
		if prop and not prop:IsNull() then
			UTIL_Remove(prop)
		end
	end)
end

function modifier_overvodka_store_skin_1:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	_RemoveLitProp(parent.lit1)
	_RemoveLitProp(parent.lit2)
	parent.lit1 = SpawnEntityFromTableSynchronous("prop_dynamic", {model = "models/litvin/litenergy/lit_energy.vmdl"})
	if parent.lit1 and not parent.lit1:IsNull() then
		parent.lit1:FollowEntityMerge(parent, "attach_attack1")
	end
	parent.lit2 = SpawnEntityFromTableSynchronous("prop_dynamic", {model = "models/litvin/litenergy/lit_energy.vmdl"})
	if parent.lit2 and not parent.lit2:IsNull() then
		parent.lit2:FollowEntityMerge(parent, "attach_attack2")
	end
	self.lit1 = parent.lit1
	self.lit2 = parent.lit2
end

function modifier_overvodka_store_skin_1:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	local l1 = (parent and not parent:IsNull() and parent.lit1) or self.lit1
	local l2 = (parent and not parent:IsNull() and parent.lit2) or self.lit2
	if parent and not parent:IsNull() then
		parent.lit1 = nil
		parent.lit2 = nil
	end
	self.lit1 = nil
	self.lit2 = nil
	_RemoveLitProp(l1)
	_RemoveLitProp(l2)
end