function CDOTA_BaseNPC:HasTalent(talentName)
    talentName = string.lower(talentName)
    if self:HasAbility(talentName) then
        local ability = self:FindAbilityByName(talentName)
        if ability and ability:GetLevel() > 0 then
            return true
        end
    end
    return false
end

function CDOTA_BaseNPC:FindTalentValue(talentName, key)
    talentName = string.lower(talentName)
    if self:HasTalent(talentName) then
        local value_name = key or "value"
        return self:FindAbilityByName(talentName):GetSpecialValueFor(value_name)
    end
    return 0
end

function CDOTA_BaseNPC:HasShard()
    if self:HasModifier("modifier_item_aghanims_shard") then
        return true
    end
    return false
end

function CDOTA_BaseNPC:HasArcana()
    if self:HasModifier("modifier_sans_arcana") or self:HasModifier("modifier_invincible_arcana") then
        return true
    end
    return false
end

function CDOTA_BaseNPC:HasMellstroyArcanaSkin()
    if self:HasModifier("modifier_overvodka_store_skin_14") then
        return true
    end
    return false
end

function CDOTA_BaseNPC:RemoveAllDefaultItems()
    local hero_name = self:GetUnitName()
    local children = self:GetChildren()
    --print(hero_name, "hero_name")
    for k, child in pairs(children) do
        --print(child:GetClassname())
        if child and child:GetClassname() == "dota_item_wearable" then
            local model_name = child:GetModelName()
            --print("model_name", model_name)
            child:SetModel("models/development/invisiblebox.vmdl")
			child:AddEffects(EF_NODRAW)
            UTIL_Remove(child)
        end
    end
end