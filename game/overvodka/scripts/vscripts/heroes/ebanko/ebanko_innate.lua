ebanko_innate = class({})


LinkLuaModifier( "modifier_ebanko_innate", "heroes/ebanko/ebanko_innate", LUA_MODIFIER_MOTION_NONE )

function ebanko_innate:GetIntrinsicModifierName()
	return "modifier_ebanko_innate"
end

modifier_ebanko_innate = class({})

function modifier_ebanko_innate:IsHidden() return false end
function modifier_ebanko_innate:IsDebuff() return false end
function modifier_ebanko_innate:IsPurgable() return false end

function modifier_ebanko_innate:OnCreated()
	local ability = self:GetAbility()
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "steal_range" ) or 0
	self.steal = 1
end

function modifier_ebanko_innate:OnRefresh()
	local ability = self:GetAbility()
	self.radius = (ability and not ability:IsNull()) and ability:GetSpecialValueFor( "steal_range" ) or 0
	self.steal = 1
end

function modifier_ebanko_innate:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_HERO_KILLED,
	}
end

function modifier_ebanko_innate:OnHeroKilled( params )
	if not IsServer() then return end
	if not params or not params.target or params.target:IsNull() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or parent:IsIllusion() or not parent.ModifyStrength then return end
	if params.target:GetTeamNumber()==parent:GetTeamNumber() then return end
	if params.attacker==parent then
		self:Steal( params.target )
		return
	end
	local radius = self.radius or 0
	local distance = (params.target:GetOrigin()-parent:GetOrigin()):Length2D()
	if distance<=radius then
		self:Steal( params.target )
	end
end

function modifier_ebanko_innate:Steal( target )
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent.ModifyStrength then return end
	local steal = self.steal or 1
	parent:ModifyStrength(steal)
	self:SetStackCount( self:GetStackCount() + steal )
end