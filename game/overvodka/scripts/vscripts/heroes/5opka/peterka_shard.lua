peterka_shard = class({})



function peterka_shard:IsStealable() return false end

function peterka_shard:OnSpellStart()
    if not IsServer() then return end
    local caster = self:GetCaster()
    if not IsValid(caster) then return end
    local origin = caster:GetAbsOrigin()
    EmitGlobalSound("Item.PickUpGemWorld")
    local max_r = self:GetSpecialValueFor("radius")
    if max_r <= 0 then max_r = 500 end
    local min_r = max_r * 0.75
    for _ = 1, 4 do
        local newItem = CreateItem( "item_bag_of_gold_2", nil, nil )
        if newItem then
            local drop = CreateItemOnPositionForLaunch( origin, newItem )
            if drop then
                local dropRadius = RandomFloat( min_r, max_r )
                newItem:LaunchLootInitialHeight( false, 0, 500, 0.75, origin + RandomVector( dropRadius ) )
                newItem:SetContextThink( "KillLoot", function() return OvervodkaGameMode:KillLoot( newItem, drop ) end, 20 )
            else
                UTIL_Remove( newItem )
            end
        end
    end
end