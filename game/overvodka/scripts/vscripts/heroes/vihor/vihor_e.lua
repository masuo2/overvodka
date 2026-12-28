vihor_e = class({})
LinkLuaModifier( "modifier_vihor_e", "heroes/vihor/vihor_e", LUA_MODIFIER_MOTION_NONE )
LinkLuaModifier( "modifier_vihor_e_cooldown", "heroes/vihor/vihor_e", LUA_MODIFIER_MOTION_NONE )

function vihor_e:Precache(context)
    PrecacheResource("particle", "particles/heroes/vihor/vihor_e_aoe.vpcf", context)
end

function vihor_e:GetIntrinsicModifierName()
	return "modifier_vihor_e"
end

function vihor_e:GetBehavior()
    if self:GetCaster():HasShard() then return DOTA_ABILITY_BEHAVIOR_NO_TARGET + DOTA_ABILITY_BEHAVIOR_IMMEDIATE end
    return DOTA_ABILITY_BEHAVIOR_PASSIVE
end

function vihor_e:GetCooldown(level)
    if self:GetCaster():HasShard() then return self:GetSpecialValueFor("shard_cooldown") end
    return self.BaseClass.GetCooldown(self, level)
end

function vihor_e:GetManaCost(level)
    if self:GetCaster():HasShard() then return self:GetSpecialValueFor("shard_mana_cost") end
    return 0
end

function vihor_e:GetCastRange(location, target)
    if self:GetCaster():HasShard() then return self:GetSpecialValueFor("shard_radius") end
    return 0
end

function vihor_e:OnInventoryContentsChanged()
    if not IsServer() then return end
    local caster = self:GetCaster()
    local shard = caster:HasShard()
    if shard == (self.shard_active or false) then return end
    self.shard_active = shard
    if shard then
        local remaining = self:GetCooldownTimeRemaining()
        if remaining > 0 then
            caster:AddNewModifier(caster, self, "modifier_vihor_e_cooldown", {duration = remaining})
        end
        self:EndCooldown()
    else
        local cooldown = caster:FindModifierByName("modifier_vihor_e_cooldown")
        local remaining = 0
        if IsValid(cooldown) then
            remaining = cooldown:GetRemainingTime()
            cooldown:Destroy()
        end
        self:EndCooldown()
        if remaining > 0 then self:StartCooldown(remaining) end
    end
end

vihor_e.OnHeroCalculateStatBonus = vihor_e.OnInventoryContentsChanged

function vihor_e:ApplyUgar(target)
    local caster = self:GetCaster()
    target:AddNewModifier(caster, self, "modifier_shadow_shaman_voodoo", {duration = self:GetSpecialValueFor("hex_duration")})
    ApplyDamage({victim = target, attacker = caster, damage = self:GetSpecialValueFor("damage"),
        damage_type = DAMAGE_TYPE_PURE, ability = self})
end

function vihor_e:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not caster:HasShard() then return end
    EmitSoundOn("vihor_e", caster)
    local position = caster:GetAbsOrigin()
    local radius = self:GetSpecialValueFor("shard_radius")
    local particle = ParticleManager:CreateParticle("particles/heroes/vihor/vihor_e_aoe.vpcf", PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(particle, 0, position)
    -- CP2: размер и скорость расширения оригинального эффекта Oracle.
    ParticleManager:SetParticleControl(particle, 2, Vector(radius, radius, radius))
    ParticleManager:ReleaseParticleIndex(particle)
    local enemies = FindUnitsInRadius(caster:GetTeamNumber(), position, nil,
        radius, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO,
        DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
    for _, enemy in ipairs(enemies) do
        if IsValid(enemy) and enemy:IsAlive() and not enemy:IsDebuffImmune() then
            self:ApplyUgar(enemy)
            if not IsValid(caster, self) then return end
        end
    end
end

modifier_vihor_e = class({})

function modifier_vihor_e:IsHidden() return true end
function modifier_vihor_e:IsDebuff() return false end
function modifier_vihor_e:IsPurgable() return false end

function modifier_vihor_e:DeclareFunctions()
    return { MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT }
end

function modifier_vihor_e:GetModifierIncomingDamageConstant(params)
    if not IsServer() then return 0 end
    local parent = self:GetParent()
    if params.damage <= 0 or params.damage_category ~= DOTA_DAMAGE_CATEGORY_ATTACK or params.attacker == parent then return 0 end
    if parent:PassivesDisabled() or parent:IsIllusion() then return 0 end
    local attacker, ability = params.attacker, self:GetAbility()
    if not IsValid(attacker) or not attacker:IsRealHero() then return 0 end
    if parent:HasShard() then
        if parent:HasModifier("modifier_vihor_e_cooldown") then return 0 end
    elseif not ability:IsCooldownReady() then
        return 0
    end
    if not RollPercentage(ability:GetSpecialValueFor("chance")) then return 0 end
    local blocked = ability:GetSpecialValueFor("blocked") == 1 and params.damage or 0
    if parent:HasShard() then
        local cooldown = ability:GetSpecialValueFor("AbilityCooldown") * parent:GetCooldownReduction()
        parent:AddNewModifier(parent, ability, "modifier_vihor_e_cooldown", {duration = cooldown})
    else
        ability:UseResources(false, false, false, true)
    end
    ability:ApplyUgar(attacker)
    if not IsValid(parent, self, ability) then return -blocked end
    EmitSoundOn("vihor_e", parent)
    if blocked > 0 then parent:HealWithParams(blocked, ability, false, false, parent, false) end
    return -blocked
end

modifier_vihor_e_cooldown = class({})

function modifier_vihor_e_cooldown:IsHidden() return false end
function modifier_vihor_e_cooldown:IsDebuff() return false end
function modifier_vihor_e_cooldown:IsPurgable() return false end
function modifier_vihor_e_cooldown:RemoveOnDeath() return false end
function modifier_vihor_e_cooldown:GetTexture() return "vihor_e" end
