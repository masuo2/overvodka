LinkLuaModifier("modifier_vihor_innate", "heroes/vihor/vihor_innate", LUA_MODIFIER_MOTION_NONE)

vihor_innate = class({})

function vihor_innate:GetIntrinsicModifierName()
    return "modifier_vihor_innate"
end

modifier_vihor_innate = class({})

function modifier_vihor_innate:IsHidden() return true end
function modifier_vihor_innate:IsPurgable() return false end
function modifier_vihor_innate:RemoveOnDeath() return false end

function modifier_vihor_innate:DeclareFunctions()
    return {
        MODIFIER_EVENT_ON_ATTACK_LANDED,
    }
end

function modifier_vihor_innate:OnAttackLanded(params)
    if not IsServer() then return end

    local parent = self:GetParent()
    if params.attacker ~= parent then return end

    if parent:PassivesDisabled() or parent:IsIllusion() then return end

    local target = params.target
    if not IsValid(target) or not target:IsAlive() then return end
    if target:GetTeamNumber() == parent:GetTeamNumber() then return end

    if target:IsBuilding() or target:IsOther() then return end

    local innate = self:GetAbility()
    if not IsValid(innate) then return end

    local q = parent:FindAbilityByName("vihor_q")
    if not IsValid(q) or q:GetLevel() <= 0 then return end

    local duration_pct = innate:GetSpecialValueFor("duration_pct")
    local damage_pct = innate:GetSpecialValueFor("damage_pct")

    if duration_pct <= 0 and damage_pct <= 0 then return end

    local base_duration = q:GetSpecialValueFor("duration")
    local base_damage = q:GetSpecialValueFor("damage")

    local dur = base_duration * (duration_pct / 100.0)
    local dmg = base_damage * (damage_pct / 100.0)

    local p = ParticleManager:CreateParticle("particles/heroes/vihor/vihor_innate_pool.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(p, 0, target:GetAbsOrigin())
    ParticleManager:ReleaseParticleIndex(p)

	local enemies = FindUnitsInRadius(parent:GetTeamNumber(), target:GetAbsOrigin(),
		nil, innate:GetSpecialValueFor("radius"), DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		0, 0, false)

		local damage_table = {attacker = parent, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL, ability = q}
		for _,enemy in ipairs(enemies) do
			if IsValid(enemy) and enemy:IsAlive() then
				if dur > 0 then
					enemy:AddNewModifier(parent, q, "modifier_vihor_q_slow", {duration = dur * (1 - enemy:GetStatusResistance())})
				end

				if dmg > 0 then
					damage_table.victim = enemy
					ApplyDamage(damage_table)
					if not IsValid(parent, q) then return end
				end
			end
		end
	end
