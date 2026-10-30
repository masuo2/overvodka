(function () {
    "use strict";

    const root = $.GetContextPanel();
    const labelID = "OvervodkaAbilityGoldCost";
    let labels = [];
    let scheduled = false;
    let retries = 0;

    function Update() {
        scheduled = false;
        if (!root.IsValid()) return;

        const branch = FindDotaHudElement("AbilitiesAndStatBranch");
        const container = branch && branch.FindChildTraverse("abilities");
        if (container) {
            for (let i = 0; i < container.GetChildCount(); i++) {
                const label = container.GetChild(i).FindChildTraverse(labelID);
                if (label && labels.indexOf(label) === -1) labels.push(label);
            }
        }
        labels = labels.filter((label) => label.IsValid());
        for (const label of labels) label.visible = false;
        if (Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_POST_GAME)) return;

        const unit = Players.GetLocalPlayerPortraitUnit();
        if (unit === -1 || !Entities.IsValidEntity(unit)) return;
        const data = CustomNetTables.GetTableValue("ability_gold_costs", String(unit));
        if (!data || data.unit_name !== Entities.GetUnitName(unit) || !data.abilities) return;

        const matched = new Set();
        if (container) {
            for (let i = 0; i < container.GetChildCount(); i++) {
                const button = container.GetChild(i);
                const image = button.FindChildTraverse("AbilityImage");
                const buttonSize = button.FindChildTraverse("ButtonSize");
                const name = image && image.abilityname;
                if (!name || !buttonSize) continue;

                const ability = Entities.GetAbilityByName(unit, name);
                const entry = data.abilities[String(ability)];
                if (!entry || entry.ability_name !== name || Number(entry.ability_entindex) !== ability
                    || !(Number(entry.cost) > 0) || Abilities.IsHidden(ability)
                    || Abilities.GetCaster(ability) !== unit) continue;

                let label = buttonSize.FindChildTraverse(labelID);
                if (!label) {
                    label = $.CreatePanel("Label", root, labelID);
                    label.AddClass("OvervodkaAbilityGoldCost");
                    label.hittest = false;
                    label.hittestchildren = false;
                    label.SetParent(buttonSize);
                }
                if (labels.indexOf(label) === -1) labels.push(label);
                label.text = String(entry.cost);
                label.SetHasClass("HasManaCost", Abilities.GetManaCost(ability) > 0);
                label.visible = true;
                matched.add(String(ability));
            }
        }

        const pending = Object.keys(data.abilities).some((index) => !matched.has(index));
        if (pending && retries < 10) {
            retries++;
            scheduled = true;
            $.Schedule(0.1, Update);
        }
    }

    function ScheduleUpdate() {
        retries = 0;
        if (scheduled || !root.IsValid()) return;
        scheduled = true;
        $.Schedule(0.03, Update);
    }

    CustomNetTables.SubscribeNetTableListener("ability_gold_costs", function (_, key) {
        if (key === String(Players.GetLocalPlayerPortraitUnit())) ScheduleUpdate();
    });
    [
        "dota_player_update_selected_unit",
        "dota_player_update_query_unit",
        "dota_portrait_ability_layout_changed",
        "dota_player_learned_ability",
        "dota_player_gained_level",
        "game_rules_state_change",
    ].forEach((event) => GameEvents.Subscribe(event, ScheduleUpdate));
    ScheduleUpdate();
})();