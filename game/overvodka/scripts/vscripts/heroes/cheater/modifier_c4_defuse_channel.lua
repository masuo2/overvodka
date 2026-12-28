modifier_c4_defuse_channel = class({})

function modifier_c4_defuse_channel:IsHidden() return true end
function modifier_c4_defuse_channel:IsPurgable() return false end

function modifier_c4_defuse_channel:OnCreated(kv)
    if not IsServer() then return end
    local ability = self:GetAbility()
    local channel_time = 6
    if ability and not ability:IsNull() then
        local val = ability:GetSpecialValueFor("defuse_time")
        if val and val > 0 then
            channel_time = val
        end
    end
    self.channel_time = channel_time
    self:StartIntervalThink(self.channel_time)
end

function modifier_c4_defuse_channel:OnIntervalThink()
    if not IsServer() then return end
    self:StartIntervalThink(-1)

    local bomb = self:GetParent()
    if not bomb or bomb:IsNull() then
        self:Destroy()
        return
    end
    EmitSoundOn("Hero_Techies.StasisTrap.Stun", bomb)
    bomb:RemoveModifierByName("modifier_c4_bomb")
    bomb:AddNoDraw()
    Timers:CreateTimer(FrameTime(), function()
        if bomb and not bomb:IsNull() and bomb:IsAlive() then
            bomb:ForceKill(false)
        end
    end)
    self:Destroy()
end