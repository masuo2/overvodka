const PlanningHintRoot = $.GetContextPanel();
const PLANNING_HINT_TEST_STEAM_IDS = {
    "1362960359": true,
};
const PLANNING_HINT_REVEAL_DELAY_MS = 2000;

let PlanningHintDialog = null;
let PlanningHintClosed = false;
let PlanningHintScheduledSelectionTime = 0;

function GetPlanningHintDialog() {
    if (PlanningHintDialog && PlanningHintDialog.IsValid && PlanningHintDialog.IsValid()) {
        return PlanningHintDialog;
    }

    PlanningHintDialog = PlanningHintRoot.FindChildTraverse("PlanningHintDialog");
    return PlanningHintDialog;
}

function ShouldShowPlanningHintForPlayer() {
    if (GameUI.CustomUIConfig().hero_pick_hint_eligible === true) {
        return true;
    }

    const localPlayerID = Players.GetLocalPlayer();
    const steamData = CustomNetTables.GetTableValue("players", `player_${localPlayerID}_steamid`);
    const steamID = steamData ? String(steamData.steamid || "") : "";
    if (PLANNING_HINT_TEST_STEAM_IDS[steamID]) {
        return true;
    }

    const playerProfile = CustomNetTables.GetTableValue("players", `player_${localPlayerID}`);
    return !!(playerProfile && Number(playerProfile.hero_pick_hint || 0) === 1);
}

function GetPlanningHintSelectedHero() {
    const playerInfo = Game.GetPlayerInfo(Players.GetLocalPlayer()) || Game.GetLocalPlayerInfo();
    return String(playerInfo && playerInfo.player_selected_hero || "");
}

function GetPlanningHintSelectionTime() {
    const selectedHero = GetPlanningHintSelectedHero();
    const config = GameUI.CustomUIConfig();
    if (!selectedHero) {
        config.planning_hint_selected_hero = "";
        config.planning_hint_selected_at_ms = 0;
        return 0;
    }

    if (config.planning_hint_selected_hero !== selectedHero || !config.planning_hint_selected_at_ms) {
        config.planning_hint_selected_hero = selectedHero;
        config.planning_hint_selected_at_ms = Date.now();
    }

    return Number(config.planning_hint_selected_at_ms || 0);
}

function SchedulePlanningHintReveal(selectionTime) {
    if (!selectionTime || PlanningHintScheduledSelectionTime === selectionTime) {
        return;
    }

    const remainingMs = Math.max(0, PLANNING_HINT_REVEAL_DELAY_MS - (Date.now() - selectionTime));
    PlanningHintScheduledSelectionTime = selectionTime;
    $.Schedule(Math.max(0.05, remainingMs / 1000), function () {
        if (PlanningHintScheduledSelectionTime === selectionTime) {
            PlanningHintScheduledSelectionTime = 0;
            UpdatePlanningHintVisibility();
        }
    });
}

function UpdatePlanningHintVisibility() {
    const dialog = GetPlanningHintDialog();
    if (!dialog) {
        $.Schedule(0.05, UpdatePlanningHintVisibility);
        return;
    }

    const selectionTime = GetPlanningHintSelectionTime();
    const revealDelayElapsed = selectionTime > 0 && Date.now() - selectionTime >= PLANNING_HINT_REVEAL_DELAY_MS;
    const shouldShow = !PlanningHintClosed &&
        Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_STRATEGY_TIME) &&
        revealDelayElapsed &&
        ShouldShowPlanningHintForPlayer();

    dialog.SetHasClass("Visible", shouldShow);
    dialog.visible = shouldShow;

    if (!PlanningHintClosed && selectionTime > 0 && !revealDelayElapsed) {
        SchedulePlanningHintReveal(selectionTime);
    }
}

function ClosePlanningHint() {
    PlanningHintClosed = true;
    UpdatePlanningHintVisibility();
}

function PlanningHintThink() {
    if (!PlanningHintRoot || !PlanningHintRoot.IsValid || !PlanningHintRoot.IsValid()) {
        return;
    }

    UpdatePlanningHintVisibility();
    if (!PlanningHintClosed && !Game.GameStateIsAfter(DOTA_GameState.DOTA_GAMERULES_STATE_STRATEGY_TIME)) {
        $.Schedule(0.1, PlanningHintThink);
    }
}

(function () {
    if (Game.IsInToolsMode && Game.IsInToolsMode()) return;

    GameEvents.Subscribe("game_rules_state_change", UpdatePlanningHintVisibility);
    GameEvents.Subscribe("dota_player_update_hero_selection", UpdatePlanningHintVisibility);
    CustomNetTables.SubscribeNetTableListener("players", function (_tableName, key) {
        const localPlayerKey = `player_${Players.GetLocalPlayer()}`;
        if (key === localPlayerKey || key === `${localPlayerKey}_steamid`) {
            UpdatePlanningHintVisibility();
        }
    });
    $.Schedule(0.0, PlanningHintThink);
})();
