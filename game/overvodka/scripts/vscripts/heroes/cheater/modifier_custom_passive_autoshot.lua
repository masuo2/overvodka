modifier_custom_passive_autoshot = class({})

function modifier_custom_passive_autoshot:IsHidden() return true end
function modifier_custom_passive_autoshot:IsPurgable() return false end
function modifier_custom_passive_autoshot:IsPermanent() return true end

function modifier_custom_passive_autoshot:OnCreated()
    if not IsServer() then return end

    self:StartIntervalThink(0.05)
end

function modifier_custom_passive_autoshot:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not parent or parent:IsNull() or not parent:IsAlive() then return end
    if parent:IsStunned() or parent:IsDisarmed() or parent:IsCommandRestricted() or parent:IsInvisible() or parent:IsOutOfGame() then return end

    local now = GameRules:GetGameTime()
    local attack_interval = parent:GetSecondsPerAttack(true)
    if self.last_attack_time and now < self.last_attack_time + attack_interval then return end
    if self.next_scan_time and now < self.next_scan_time then return end

    local attack_range = parent:Script_GetAttackRange()
    local enemies = FindUnitsInRadius(
        parent:GetTeamNumber(),
        parent:GetAbsOrigin(),
        nil,
        attack_range,
        DOTA_UNIT_TARGET_TEAM_ENEMY,
        DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
        DOTA_UNIT_TARGET_FLAG_FOW_VISIBLE,
        FIND_CLOSEST,
        false
    )

    if #enemies > 0 then
        local target = enemies[1]
        if target and not target:IsNull() and target:IsAlive() then
            parent:PerformAttack(target, true, true, false, false, true, false, false)
            self.last_attack_time = now
            self.next_scan_time = nil
        end
    else
        self.next_scan_time = now + 0.1
    end
end