LinkLuaModifier("modifier_visitor_innate", "heroes/pale_visitor/visitor_innate", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_visitor_screamer", "heroes/pale_visitor/visitor_innate", LUA_MODIFIER_MOTION_NONE)

visitor_innate = class({})



function visitor_innate:GetIntrinsicModifierName()
    return "modifier_visitor_innate"
end


modifier_visitor_innate = class({})

function modifier_visitor_innate:IsHidden() return true end
function modifier_visitor_innate:IsPurgable() return false end
function modifier_visitor_innate:RemoveOnDeath() return false end

function modifier_visitor_innate:OnCreated()
	if not IsServer() then return end
	local gm = GameRules:GetGameModeEntity()
	if gm then
		gm:SetDaynightCycleAdvanceRate( 2.0 )
	end
end

function modifier_visitor_innate:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_EVENT_ON_DEATH,
	}
end

function modifier_visitor_innate:GetModifierPreAttack_BonusDamage()
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:IsHero() or parent:PassivesDisabled() then
		return 0
	end

	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		return 0
	end

	local str = parent:GetStrength()
	local agi = parent:GetAgility()
	local int = parent:GetIntellect(false)
	local total = str + agi + int

	return math.floor(total * ability:GetSpecialValueFor("dmg_per_attr"))
end

function modifier_visitor_innate:OnDeath(params)
    if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
    if params.unit ~= parent then return end
	if not params.attacker or params.attacker:IsNull() then return end
	if params.attacker:GetTeamNumber() == parent:GetTeamNumber() then return end

	local killer = params.attacker
	if not killer:IsRealHero() then
		local owner = killer:GetOwner()
		if owner and not owner:IsNull() and owner.IsRealHero and owner:IsRealHero() then
			killer = owner
		else
			local pid = killer.GetPlayerOwnerID and killer:GetPlayerOwnerID() or -1
			if pid and pid ~= -1 then
				killer = PlayerResource:GetSelectedHeroEntity(pid)
			else
				killer = nil
			end
		end
	end
	if not killer or killer:IsNull() or not killer.AddNewModifier then return end

	killer:AddNewModifier(parent, self:GetAbility(), "modifier_visitor_screamer", {duration = 1})
end

modifier_visitor_screamer = class({})

function modifier_visitor_screamer:IsPurgable() return false end
function modifier_visitor_screamer:IsHidden() return true end

function modifier_visitor_screamer:OnCreated()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local playerID = parent:GetPlayerOwnerID()
    if playerID ~= nil and playerID ~= -1 then
        local player = PlayerResource:GetPlayer(playerID)
        if player then
            CustomGameEventManager:Send_ServerToPlayer(player, "VisitorScreamerTrue", {})
		end
    end
end

function modifier_visitor_screamer:OnDestroy()
    if not IsServer() then return end
    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    local playerID = parent:GetPlayerOwnerID()
    if playerID ~= nil and playerID ~= -1 then
        local player = PlayerResource:GetPlayer(playerID)
        if player then
            CustomGameEventManager:Send_ServerToPlayer(player, "VisitorScreamerFalse", {})
        end
    end
end