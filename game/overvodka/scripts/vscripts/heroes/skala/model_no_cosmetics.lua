-- The cosmetics a player has on the original hero are drawn by the client and the server can not remove them.
-- The game hides them only while a modifier changes the model to another file, so these heroes
-- get a copy of their own model a moment after the spawn.
local MODELS = {
    ["models/skala/skala.vmdl"] = "models/skala/skala_game.vmdl",
    ["models/artur/artur.vmdl"] = "models/artur/artur_game.vmdl",
}

local GAME_MODELS = {
    npc_dota_hero_sven = "models/skala/skala_game.vmdl",
    npc_dota_hero_silencer = "models/artur/artur_game.vmdl",
}

LinkLuaModifier("modifier_model_no_cosmetics", "heroes/skala/model_no_cosmetics", LUA_MODIFIER_MOTION_NONE)

modifier_model_no_cosmetics = class({})

function modifier_model_no_cosmetics:IsHidden() return true end
function modifier_model_no_cosmetics:IsDebuff() return false end
function modifier_model_no_cosmetics:IsPurgable() return false end
function modifier_model_no_cosmetics:RemoveOnDeath() return false end
function modifier_model_no_cosmetics:GetPriority() return MODIFIER_PRIORITY_LOW end

function modifier_model_no_cosmetics:DeclareFunctions() return { MODIFIER_PROPERTY_MODEL_CHANGE } end
-- every client asks this on its own, so the answer can not depend on data that only the server has
function modifier_model_no_cosmetics:GetModifierModelChange()
    return GAME_MODELS[self:GetParent():GetUnitName()]
end

-- events.lua swaps the model for an instant after the pick and remembers its name, so wait until that is over
function HideHeroCosmetics(unit)
    local calm = 0
    Timers:CreateTimer(0.25, function()
        if not unit or unit:IsNull() or unit:HasModifier("modifier_model_no_cosmetics") then return end
        local base = unit:GetModelName()
        calm = MODELS[base] and calm + 1 or 0
        if calm < 6 or GameRules:State_Get() <= DOTA_GAMERULES_STATE_HERO_SELECTION then return 0.25 end
        unit:AddNewModifier(unit, nil, "modifier_model_no_cosmetics", {})
    end)
end
