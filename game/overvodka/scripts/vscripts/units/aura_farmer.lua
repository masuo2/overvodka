function Spawn()
    Timers:CreateTimer(function()
        return AuraFarmerThink()
    end)
end

function AuraFarmerThink()
    if not thisEntity or thisEntity:IsNull() or not thisEntity:IsAlive() then return nil end

    local owner = thisEntity:GetOwner()
    if not owner or owner:IsNull() or not owner:IsAlive() then return 0.25 end

    local owner_position = owner:GetAbsOrigin()
    local farmer_position = thisEntity:GetAbsOrigin()
    local offset = farmer_position - owner_position
    local distance = offset:Length2D()

    if distance > 1400 then
        local destination = owner_position + RandomVector(RandomInt(250, 450))
        FindClearSpaceForUnit(thisEntity, destination, true)
    elseif distance > 450 then
        local direction = offset:Length2D() > 0 and offset:Normalized() or owner:GetForwardVector()
        thisEntity:MoveToPosition(owner_position + direction * 350)
    elseif distance < 250 then
        local direction = offset:Length2D() > 0 and offset:Normalized() or RandomVector(1)
        thisEntity:MoveToPosition(owner_position + direction * 350)
    end

    return 0.25
end
