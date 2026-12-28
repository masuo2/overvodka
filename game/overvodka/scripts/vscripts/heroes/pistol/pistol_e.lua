LinkLuaModifier("modifier_pango_bonus", "heroes/pistol/pistol_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pistol_e_swap", "heroes/pistol/pistol_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pistol_e_damage", "heroes/pistol/pistol_e", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_pistol_mute", "heroes/pistol/pistol_r", LUA_MODIFIER_MOTION_NONE)

pistol_e = class({})

function pistol_e:Precache(ctx)
    PrecacheResource("model", "models/heroes/pangolier/pangolier_gyroshell2.vmdl", ctx)
    PrecacheResource("particle_folder", "particles/units/heroes/hero_pangolier", ctx)
    PrecacheResource("soundfile", "soundevents/heroes/pistol_sounds.vsndevts", ctx)
    PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_pangolier.vsndevts", ctx)
end

function pistol_e:GetIntrinsicModifierName()
    return "modifier_pango_bonus"
end

function pistol_e:OnAbilityPhaseStart()
	if IsServer() then
		local caster = self:GetCaster()
		if caster and not caster:IsNull() and not caster:HasModifier("modifier_pistol_mute") then
			caster:EmitSound("pistol_e")
		end
	end
    return true
end

function pistol_e:OnAbilityPhaseInterrupted()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if caster and not caster:IsNull() then
		caster:StopSound("pistol_e")
	end
end

function pistol_e:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	local duration = math.max(0.05, self:GetSpecialValueFor("duration"))
	caster:StopSound("pistol_w")
	local vDir = caster:GetForwardVector()
	local vTargetPos = caster:GetAbsOrigin() + vDir
	local kv = {}
	kv[ "duration" ] = duration
	kv[ "vTargetX" ] = vTargetPos.x
	kv[ "vTargetY" ] = vTargetPos.y
	kv[ "vTargetZ" ] = vTargetPos.z

	caster:AddNewModifier(caster, self, "modifier_pangolier_gyroshell", kv)
	caster:AddNewModifier(caster, self, "modifier_pistol_e_swap", {duration = duration})
	caster:AddNewModifier(caster, self, "modifier_pistol_mute", {duration = duration})
	caster:AddNewModifier(caster, self, "modifier_pistol_e_damage", {duration = duration + 0.03})
end


pistol_e_stop = class({})



function pistol_e_stop:OnSpellStart()
	if not IsServer() then return end
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then return end
	caster:StopSound("pistol_e")
	caster:RemoveModifierByName("modifier_pangolier_gyroshell")
	caster:RemoveModifierByName("modifier_pistol_e_swap")
	caster:RemoveModifierByName("modifier_pistol_mute")
	caster:RemoveModifierByName("modifier_pistol_e_damage")
end


modifier_pistol_e_swap = class({})

function modifier_pistol_e_swap:IsPurgable() return false end
function modifier_pistol_e_swap:IsHidden() return true end

function modifier_pistol_e_swap:OnCreated()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if parent:FindAbilityByName("pistol_e") and parent:FindAbilityByName("pistol_e_stop") then
		parent:SwapAbilities("pistol_e", "pistol_e_stop", false, true)
		self._swapped = true
	end
	self:StartIntervalThink(0.05)
end

function modifier_pistol_e_swap:OnIntervalThink()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() or not parent:HasModifier("modifier_pangolier_gyroshell") then
		self:Destroy()
	end
end

function modifier_pistol_e_swap:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if not parent or parent:IsNull() then return end
	if self._swapped and parent:FindAbilityByName("pistol_e") and parent:FindAbilityByName("pistol_e_stop") then
		parent:SwapAbilities("pistol_e_stop", "pistol_e", false, true)
		self._swapped = false
	end
	if not parent:HasModifier("modifier_pangolier_gyroshell") then
		parent:RemoveModifierByName("modifier_pistol_e_damage")
	end
end


modifier_pango_bonus = class({})
function modifier_pango_bonus:IsHidden() return true end
function modifier_pango_bonus:IsPurgable() return false end
function modifier_pango_bonus:GetPriority() return MODIFIER_PRIORITY_ULTRA + 10001 end


modifier_pistol_e_damage = class({})

function modifier_pistol_e_damage:IsHidden() return true end
function modifier_pistol_e_damage:IsPurgable() return false end

function modifier_pistol_e_damage:OnCreated()
	local ability = self:GetAbility()
	self.damage_reduction = (ability and not ability:IsNull()) and ability:GetSpecialValueFor("damage_reduction") or 0
end

function modifier_pistol_e_damage:OnRefresh()
	self:OnCreated()
end

function modifier_pistol_e_damage:OnDestroy()
	if not IsServer() then return end
	local parent = self:GetParent()
	if parent and not parent:IsNull() and parent:IsAlive() then
		parent:StartGesture(ACT_DOTA_OVERRIDE_ABILITY_3)
	end
end

function modifier_pistol_e_damage:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE
	}
end

function modifier_pistol_e_damage:GetModifierIncomingDamage_Percentage()
	return -(self.damage_reduction or 0)
end