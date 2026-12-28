(function () {
    "use strict";
    const root = $.GetContextPanel();
    const shared = GetOvervodkaUiSharedState();
    if (shared.cooldownHUDCleanup) shared.cooldownHUDCleanup();
    const entries = {}, revisions = {}, generations = {}, subscriptions = [];
    let bindings = [], stopped = false, bindingScheduled = false, refreshScheduled = false, lastSyncedUnit = -1, ticking = false, retries = 0;

    function Alive(panel) { return !!(panel && panel.IsValid()); }
    function Restore(binding) {
        if (Alive(binding.overlay)) binding.overlay.visible = false;
        if (Alive(binding.native)) {
            if (binding.opacity) binding.native.style.opacity = binding.opacity;
            else binding.native.ClearPropertyFromCode("opacity");
        }
    }
    function ResetBindings() { bindings.forEach(Restore); bindings = []; }
    function Stop() {
        if (stopped) return;
        stopped = true;
        ResetBindings();
        subscriptions.forEach(id => GameEvents.Unsubscribe(id));
    }
    shared.cooldownHUDCleanup = Stop;

    function Matches(index, entry, unit) {
        return !!entry && Number(entry.unit_entindex) === unit && Entities.IsValidEntity(unit)
            && Entities.IsValidEntity(index) && Entities.GetPlayerOwnerID(unit) === GetOvervodkaLocalPlayerID()
            && Abilities.GetCaster(index) === unit && Abilities.GetAbilityName(index) === entry.ability_name;
    }

    function Tick(drawOnly) {
        if (!drawOnly) ticking = false;
        if (stopped) return;
        if (!Alive(root) || Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_POST_GAME)) { Stop(); return; }
        const unit = Players.GetLocalPlayerPortraitUnit();
        bindings = bindings.filter(binding => {
            const entry = entries[binding.index];
            if (!Alive(binding.button) || !Alive(binding.native) || !Alive(binding.overlay)
                || !Alive(binding.image) || Number(binding.image.contextEntityIndex) !== binding.index
                || !Matches(binding.index, entry, unit)) { Restore(binding); ScheduleBind(false); return false; }
            const remaining = Abilities.GetCooldownTimeRemaining(binding.index);
            if (!(remaining > 0)) { Restore(binding); ScheduleBind(false); return false; }
            const phase = binding.button.BHasClass("ability_phase") ||
                (Alive(binding.panel) && binding.panel.BHasClass("ability_phase"));
            if (phase) { Restore(binding); return true; }
            binding.overlay.visible = true;
            binding.native.style.opacity = "0";
            const ratio = Math.max(0, Math.min(1, remaining / Number(entry.length)));
            binding.overlay.style.clip = "radial(50% 50%, 0deg, " + (-360 * ratio) + "deg)";
            return true;
        });
        if (bindings.length && !ticking) { ticking = true; $.Schedule(1 / 60, Tick); }
    }

    function Bind() {
        bindingScheduled = false;
        if (stopped || !Alive(root)) return;
        ResetBindings();
        const unit = Players.GetLocalPlayerPortraitUnit();
        const pending = Object.keys(entries).filter(index => Matches(Number(index), entries[index], unit));
        if (!pending.length) return;
        const seen = new Set(), matched = new Set();
        function Walk(panel, abilityPanel) {
            if (!Alive(panel)) return;
            if (panel.paneltype === "DOTAAbilityPanel" || panel.BHasClass("InventoryItem")) abilityPanel = panel;
            if (panel.id === "Cooldown" && !seen.has(panel)) {
                seen.add(panel);
                const button = panel.GetParent();
                const native = panel.FindChildTraverse("CooldownOverlay");
                const timer = panel.FindChildTraverse("CooldownTimer");
                for (const name of ["AbilityImage", "ItemImage"]) {
                    const image = button && button.FindChildTraverse(name);
                    const index = image ? Number(image.contextEntityIndex) : -1;
                    if (!Alive(native) || !Matches(index, entries[index], unit)) continue;
                    let overlay = panel.FindChildTraverse("OvervodkaCooldownOverlay");
                    if (!overlay) {
                        overlay = $.CreatePanel("Panel", root, "OvervodkaCooldownOverlay");
                        overlay.AddClass("OvervodkaCooldownOverlay");
                        overlay.hittest = false; overlay.hittestchildren = false;
                        overlay.SetParent(panel);
                        if (Alive(timer)) panel.MoveChildBefore(overlay, timer);
                    }
                    bindings.push({ index, image, button, panel: abilityPanel, native, overlay, opacity: native.style.opacity });
                    matched.add(String(index));
                    break;
                }
                return;
            }
            for (let i = 0; i < panel.GetChildCount(); i++) Walk(panel.GetChild(i), abilityPanel);
        }
        const branch = FindDotaHudElement("AbilitiesAndStatBranch");
        if (branch) Walk(branch.FindChildTraverse("abilities"), null);
        for (const id of ["inventory_items", "inventory_tpscroll_slot", "inventory_neutral_slot"]) Walk(FindDotaHudElement(id), null);
        if (pending.some(index => !matched.has(index))) ScheduleBind(false);
        if (bindings.length) Tick(true);
    }

    function ScheduleBind(reset) {
        if (reset) retries = 0;
        if (stopped || bindingScheduled || !Alive(root) || (!reset && retries >= 10)) return;
        if (!reset) retries++;
        bindingScheduled = true;
        $.Schedule(reset ? 0.03 : 0.1, Bind);
    }

    function Receive(data) {
        if (stopped || !data) return;
        function Apply(entry) {
            const index = Number(entry.ability_entindex), revision = Number(entry.revision), length = Number(entry.length);
            const generation = Number(entry.generation);
            if (!Number.isInteger(index) || index < 0 || !Number.isFinite(revision)
                || !Number.isFinite(length) || !Number.isFinite(generation) || generation < (generations[index] || 0)
                || (generation === (generations[index] || 0) && revision < (revisions[index] || 0))) return;
            generations[index] = generation;
            revisions[index] = revision;
            if (length > 0) entries[index] = entry;
            else delete entries[index];
        }
        if (data.snapshot === 1) {
            const snapshot = data.entries || {};
            for (const index of Object.keys(entries)) {
                if (Number(entries[index].unit_entindex) === Number(data.unit_entindex)
                    && Number(entries[index].revision) <= Number(data.revision) && !snapshot[index]) {
                    revisions[index] = Math.max(revisions[index] || 0, Number(data.revision));
                    delete entries[index];
                }
            }
            Object.keys(snapshot).forEach(index => Apply(snapshot[index]));
        } else Apply(data);
        ScheduleBind(true);
    }

    function RefreshNow() {
        refreshScheduled = false;
        if (stopped) return;
        ResetBindings();
        if (!Alive(root) || Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_POST_GAME)) { Stop(); return; }
        const unit = Players.GetLocalPlayerPortraitUnit();
        if (Entities.IsValidEntity(unit) && Entities.GetPlayerOwnerID(unit) === GetOvervodkaLocalPlayerID() && unit !== lastSyncedUnit) {
            lastSyncedUnit = unit;
            GameEvents.SendCustomGameEventToServer("overvodka_cooldown_sync", { unit_entindex: unit });
        }
        ScheduleBind(true);
    }

    function Refresh() {
        if (stopped || refreshScheduled) return;
        refreshScheduled = true;
        $.Schedule(0.03, RefreshNow);
    }

    subscriptions.push(GameEvents.Subscribe("overvodka_cooldown_state", Receive));
    ["dota_player_used_ability", "dota_non_player_used_ability"].forEach(name => {
        subscriptions.push(GameEvents.Subscribe(name, event => {
            for (const index of Object.keys(entries)) {
                const entry = entries[index];
                if (Number(entry.unit_entindex) === Number(event.caster_entindex) && entry.ability_name === event.abilityname) delete entries[index];
            }
            ScheduleBind(true);
        }));
    });
    ["dota_player_update_selected_unit", "dota_player_update_query_unit", "dota_portrait_ability_layout_changed",
        "dota_inventory_changed", "game_rules_state_change"].forEach(name => subscriptions.push(GameEvents.Subscribe(name, Refresh)));
    Refresh();
})();
