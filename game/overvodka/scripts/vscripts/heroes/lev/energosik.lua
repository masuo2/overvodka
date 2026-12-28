energosik = class({})

function energosik:Precache(context)
    PrecacheResource("soundfile", "soundevents/heroes/lev_sounds.vsndevts", context)
end

function energosik:OnSpellStart()
    if not IsServer() then return end

    local caster = self:GetCaster()
    if not caster or caster:IsNull() then return end

    EmitSoundOn("redbull", caster)
    caster:AddNewModifier(caster, self, "modifier_rune_haste", {
        duration = self:GetSpecialValueFor("duration"),
    })
end
