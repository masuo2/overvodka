LinkLuaModifier("modifier_kolibri_e",         "heroes/kolibri/kolibri_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_kolibri_e_evasion", "heroes/kolibri/kolibri_e", LUA_MODIFIER_MOTION_NONE)

kolibri_e = class({})

function kolibri_e:Precache(ctx)
    PrecacheResource("soundfile", "soundevents/heroes/kolibri_sounds.vsndevts", ctx)
    PrecacheResource("particle", "particles/units/heroes/hero_weaver/weaver_timelapse.vpcf", ctx)
    PrecacheResource("particle", "particles/heroes/kolibri/kolibri_e_impact.vpcf", ctx)
end

function kolibri_e:GetBehavior()
    local caster = self:GetCaster()
    local additive = (caster and not caster:IsNull() and caster:HasTalent("special_bonus_unique_kolibri_7")) and 2099200 or 0
    local behavior = self.BaseClass.GetBehavior(self)
    return (tonumber(tostring(behavior)) or 0) + additive
end

function kolibri_e:GetIntrinsicModifierName()
    local caster = self:GetCaster()
    if caster and not caster:IsNull() and not caster:IsIllusion() then
        return "modifier_kolibri_e"
    end
end

function kolibri_e:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end
    if not caster:IsAlive() then return end

    local intrinsic = caster:FindModifierByName("modifier_kolibri_e")
    self.intrinsic_modifier = intrinsic

    if not intrinsic or intrinsic:IsNull() or not intrinsic.GetOldestSnapshot then return end

    local saved_hp, saved_mana, saved_pos = intrinsic:GetOldestSnapshot()
    if saved_hp and saved_mana and saved_pos then
        local hp_before = caster:GetHealth()
        local max_hp    = caster:GetMaxHealth()

        caster:EmitSound("kolibri_e")

        local time_lapse_particle = ParticleManager:CreateParticle(
            "particles/units/heroes/hero_weaver/weaver_timelapse.vpcf",
            PATTACH_WORLDORIGIN,
            caster
        )
        ParticleManager:SetParticleControl(time_lapse_particle, 0, caster:GetAbsOrigin())
        ParticleManager:SetParticleControl(time_lapse_particle, 2, saved_pos + Vector(0,0,200))
        ParticleManager:ReleaseParticleIndex(time_lapse_particle)

        local per = ParticleManager:CreateParticle("particles/heroes/kolibri/kolibri_e_impact.vpcf", PATTACH_WORLDORIGIN, caster)
        ParticleManager:SetParticleControl(per, 3, caster:GetAbsOrigin() + Vector(0,0,200))
        ParticleManager:ReleaseParticleIndex(per)

        ProjectileManager:ProjectileDodge(caster)
        caster:Purge(false, true, false, true, true)
        caster:Stop()

        if not caster or caster:IsNull() or not caster:IsAlive() then return end

        local hp_after = math.max(saved_hp, 1)
        caster:SetHealth(hp_after)
        caster:SetMana(saved_mana)
        FindClearSpaceForUnit(caster, saved_pos, true)

        if self:GetSpecialValueFor("give_evasion") > 0 then
            local hp_after_real = caster:GetHealth()
            local restored = math.max(0, hp_after_real - hp_before)

            local evasion_pct = 0
            if max_hp and max_hp > 0 then
                evasion_pct = (restored / max_hp) * 100
            end

            evasion_pct = math.floor(evasion_pct + 0.5)
            if evasion_pct > 100 then evasion_pct = 100 end

            local duration = self:GetSpecialValueFor("duration")
            if duration and duration > 0 and evasion_pct > 0 then
                caster:AddNewModifier(caster, self, "modifier_kolibri_e_evasion", {duration = duration, evasion = evasion_pct})
            end
        end

        if caster:HasScepter() then
            local q = caster:FindAbilityByName("kolibri_q")
            if q and not q:IsNull() then
                q:EndCooldown()
                q:RefreshCharges()
            end

            local w = caster:FindAbilityByName("kolibri_w")
            if w and not w:IsNull() then
                w:EndCooldown()
            end
        end
    end
end

modifier_kolibri_e = class({})

function modifier_kolibri_e:IsPurgable()  return false end
function modifier_kolibri_e:IsDebuff()    return false end
function modifier_kolibri_e:IsHidden()    return true  end

function modifier_kolibri_e:OnCreated()
    if not IsServer() then return end

    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return end

    self.lapsed_time        = ability:GetSpecialValueFor("time_back") or 2
    self.interval           = 0.05
    self.total_saved_points = math.max(1, math.floor(self.lapsed_time / self.interval + 0.5))
    self.instances_health   = {}
    self.instances_mana     = {}
    self.instances_position = {}
    self.buf_head           = 1
    self.buf_count          = 0

    self:OnIntervalThink()
    self:StartIntervalThink(self.interval)
end

function modifier_kolibri_e:OnRefresh()
    if not IsServer() then return end
    local ability = self:GetAbility()
    if not ability or ability:IsNull() then return end
    self.lapsed_time = ability:GetSpecialValueFor("time_back") or self.lapsed_time or 2
end

function modifier_kolibri_e:GetOldestSnapshot()
    if not self.buf_count or self.buf_count <= 0 then return nil end
    local head = self.buf_head or 1
    return self.instances_health[head], self.instances_mana[head], self.instances_position[head]
end

function modifier_kolibri_e:OnIntervalThink()
    if not IsServer() then return end

    local parent = self:GetParent()
    if not parent or parent:IsNull() then return end
    if not self.instances_health or not self.total_saved_points then return end

    if parent:IsAlive() then
        local cap = self.total_saved_points
        local idx
        if self.buf_count < cap then
            idx = ((self.buf_head - 1 + self.buf_count) % cap) + 1
            self.buf_count = self.buf_count + 1
        else
            idx = self.buf_head
            self.buf_head = (self.buf_head % cap) + 1
        end
        self.instances_health[idx]   = parent:GetHealth()
        self.instances_mana[idx]     = parent:GetMana()
        self.instances_position[idx] = parent:GetAbsOrigin()
    end
end


modifier_kolibri_e_evasion = class({})

function modifier_kolibri_e_evasion:IsPurgable() return true  end
function modifier_kolibri_e_evasion:IsDebuff()   return false end
function modifier_kolibri_e_evasion:IsHidden()   return false end

function modifier_kolibri_e_evasion:OnCreated(kv)
    local ev = 0
    if IsServer() then
        ev = tonumber(kv and kv.evasion) or 0
        if ev < 0 then ev = 0 end
        if ev > 100 then ev = 100 end
        self:SetStackCount(ev)
    end
end

function modifier_kolibri_e_evasion:OnRefresh(kv)
    if not IsServer() then return end
    local ev = tonumber(kv and kv.evasion) or self:GetStackCount()
    if ev < 0 then ev = 0 end
    if ev > 100 then ev = 100 end
    self:SetStackCount(ev)
end

function modifier_kolibri_e_evasion:DeclareFunctions()
    return { MODIFIER_PROPERTY_EVASION_CONSTANT }
end

function modifier_kolibri_e_evasion:GetModifierEvasion_Constant()
    return self:GetStackCount()
end